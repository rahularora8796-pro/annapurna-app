-- 049: invoice by email.
-- Customers give an email with their name and number (customer app: required). When a bill is paid
-- (a row in payments), the invoice goes to that customer's email: a trigger queues it in invoice_mails
-- and calls the send-invoice edge function (Resend, from bill@annapurnaindore.com).
-- Staff can also send / resend an invoice to any email from the bill (invoice_mail_send).

create table if not exists public.invoice_mails (
  payment_id bigint primary key references public.payments(id) on delete cascade,
  email text not null,
  status text not null default 'queued' check (status in ('queued','sent','failed','no_key')),
  error text,
  provider_id text,
  tries int not null default 0,
  created_at timestamptz not null default now(),
  sent_at timestamptz
);
alter table public.invoice_mails enable row level security;
drop policy if exists "owner manager read invoice mails" on public.invoice_mails;
create policy "owner manager read invoice mails" on public.invoice_mails for select to authenticated
  using (public.my_role() in ('owner','manager','waiter'));

-- private key the database sends to the edge function (never shown to anyone)
insert into public.app_secrets(name, value) values ('invoice_hook_key', encode(extensions.gen_random_bytes(24), 'hex'))
  on conflict (name) do nothing;

create or replace function public.valid_email(p text) returns boolean language sql immutable as $$
  select p is not null and length(p) <= 120 and lower(trim(p)) ~ '^[a-z0-9._%+''-]+@[a-z0-9.-]+\.[a-z]{2,}$' and lower(trim(p)) !~ '\.\.'
$$;

-- customer app: save the email for this number (same trust as name: whoever orders with the number)
create or replace function public.guest_set_email(p_phone text, p_email text) returns boolean
language plpgsql security definer set search_path = public as $$
declare ph text := regexp_replace(coalesce(p_phone,''), '\D', '', 'g');
begin
  if length(ph) = 12 and ph like '91%' then ph := substr(ph, 3); end if;
  if ph !~ '^[6-9][0-9]{9}$' then raise exception 'Enter a valid 10-digit mobile number'; end if;
  if not public.valid_email(p_email) then raise exception 'Enter a valid email address'; end if;
  update public.customers set email = lower(trim(p_email)) where phone = ph;
  return found;
end $$;
revoke all on function public.guest_set_email(text, text) from public;
grant execute on function public.guest_set_email(text, text) to anon, authenticated;

-- does this number already have an email saved? (yes/no only, the email itself is never shown)
create or replace function public.guest_has_email(p_phone text) returns boolean
language sql security definer set search_path = public as $$
  select exists(select 1 from public.customers where phone = regexp_replace(coalesce(p_phone,''), '\D', '', 'g') and email is not null)
$$;
revoke all on function public.guest_has_email(text) from public;
grant execute on function public.guest_has_email(text) to anon, authenticated;

create or replace function public.invoice_mail_call(p_payment bigint) returns void
language plpgsql security definer set search_path = public, extensions as $$
begin
  perform net.http_post(
    url := 'https://rndhuavcicbchteshmgz.supabase.co/functions/v1/send-invoice',
    body := jsonb_build_object('payment_id', p_payment),
    headers := jsonb_build_object('Content-Type', 'application/json',
      'x-hook-key', (select value from public.app_secrets where name = 'invoice_hook_key')),
    timeout_milliseconds := 15000);
end $$;
revoke all on function public.invoice_mail_call(bigint) from public, anon, authenticated;

-- a paid bill: queue the invoice email if the customer has an email. Never blocks the payment.
create or replace function public.queue_invoice_mail() returns trigger
language plpgsql security definer set search_path = public as $$
declare e text;
begin
  if new.phone is null or new.inv_token is null then return new; end if;
  select email into e from public.customers where phone = new.phone and email is not null limit 1;
  if e is null then return new; end if;
  insert into public.invoice_mails(payment_id, email) values (new.id, e) on conflict (payment_id) do nothing;
  perform public.invoice_mail_call(new.id);
  return new;
exception when others then
  raise warning 'invoice mail not queued for payment %: %', new.id, sqlerrm;
  return new;
end $$;
drop trigger if exists payments_invoice_mail on public.payments;
create trigger payments_invoice_mail after insert on public.payments
  for each row execute function public.queue_invoice_mail();

-- staff: send or resend a bill's invoice to an email (also saves it on the customer if they had none)
create or replace function public.invoice_mail_send(p_payment bigint, p_email text) returns text
language plpgsql security definer set search_path = public as $$
declare p record; e text := lower(trim(coalesce(p_email,'')));
begin
  perform public.require_role(array['owner','manager','waiter']);
  if not public.valid_email(e) then raise exception 'Enter a valid email address'; end if;
  select id, phone, inv_token into p from public.payments where id = p_payment;
  if p.id is null then raise exception 'Bill not found'; end if;
  insert into public.invoice_mails(payment_id, email) values (p.id, e)
    on conflict (payment_id) do update set email = excluded.email, status = 'queued', error = null, tries = 0;
  if p.phone is not null then update public.customers set email = e where phone = p.phone and email is null; end if;
  perform public.invoice_mail_call(p.id);
  return e;
end $$;
revoke all on function public.invoice_mail_send(bigint, text) from public, anon;
grant execute on function public.invoice_mail_send(bigint, text) to authenticated;

-- staff: invoice email status of today's bills (shown on the bill)
create or replace function public.invoice_mail_status(p_ids bigint[]) returns jsonb
language sql security definer set search_path = public as $$
  select coalesce(jsonb_object_agg(payment_id, jsonb_build_object('email', email, 'status', status, 'at', coalesce(sent_at, created_at))), '{}'::jsonb)
  from public.invoice_mails where payment_id = any(p_ids) and public.my_role() in ('owner','manager','waiter')
$$;
revoke all on function public.invoice_mail_status(bigint[]) from public, anon;
grant execute on function public.invoice_mail_status(bigint[]) to authenticated;
