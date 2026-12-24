-- 051: a customer who gives the email after the bill is already paid still gets that bill's invoice
-- (paid in the last 3 hours, no invoice email yet)
create or replace function public.guest_set_email(p_phone text, p_email text) returns boolean
language plpgsql security definer set search_path = public as $$
declare ph text := regexp_replace(coalesce(p_phone,''), '\D', '', 'g'); e text := lower(trim(coalesce(p_email,''))); r record;
begin
  if length(ph) = 12 and ph like '91%' then ph := substr(ph, 3); end if;
  if ph !~ '^[6-9][0-9]{9}$' then raise exception 'Enter a valid 10-digit mobile number'; end if;
  if not public.valid_email(e) then raise exception 'Enter a valid email address'; end if;
  update public.customers set email = e where phone = ph;
  if not found then return false; end if;
  for r in select p.id from public.payments p
           where p.phone = ph and p.inv_token is not null and p.created_at > now() - interval '3 hours'
             and not exists (select 1 from public.invoice_mails m where m.payment_id = p.id)
           order by p.id desc limit 3 loop
    insert into public.invoice_mails(payment_id, email) values (r.id, e) on conflict (payment_id) do nothing;
    perform public.invoice_mail_call(r.id);
  end loop;
  return true;
end $$;
