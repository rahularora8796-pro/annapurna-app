-- 019: staff phones get a notification (with sound) for new orders and table calls, even when the app is closed.
create table if not exists public.staff_push_subs (
  id bigserial primary key,
  user_id uuid not null references public.staff(user_id) on delete cascade,
  endpoint text not null unique,
  p256dh text not null,
  auth text not null,
  created_at timestamptz not null default now()
);
alter table public.staff_push_subs enable row level security;
revoke all on public.staff_push_subs from anon, authenticated;
create index if not exists staff_push_subs_user_idx on public.staff_push_subs(user_id);

create or replace function public.save_staff_push(p_endpoint text, p_p256dh text, p_auth text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.require_role(array['owner','manager','kitchen','waiter']);
  if coalesce(p_endpoint,'') !~ '^https://' or char_length(p_endpoint) > 1000 then raise exception 'Invalid subscription'; end if;
  insert into public.staff_push_subs(user_id, endpoint, p256dh, auth) values ((select auth.uid()), p_endpoint, p_p256dh, p_auth)
  on conflict (endpoint) do update set user_id = excluded.user_id, p256dh = excluded.p256dh, auth = excluded.auth;
end $$;
create or replace function public.remove_staff_push(p_endpoint text) returns void
language sql security definer set search_path = '' as $$
  delete from public.staff_push_subs where endpoint = p_endpoint and user_id = (select auth.uid());
$$;
revoke all on function public.save_staff_push(text,text,text), public.remove_staff_push(text) from public, anon;
grant execute on function public.save_staff_push(text,text,text), public.remove_staff_push(text) to authenticated;

insert into public.app_secrets(name, value) select 'push_key', encode(gen_random_bytes(24), 'hex')
where not exists (select 1 from public.app_secrets where name = 'push_key');

-- one small call to the push function; never blocks or breaks the order itself
create or replace function public.staff_alert(p jsonb) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform net.http_post(
    url := 'https://rndhuavcicbchteshmgz.supabase.co/functions/v1/push',
    body := jsonb_build_object('action','staff') || p,
    headers := jsonb_build_object('Content-Type','application/json',
      'x-push-key',(select value from public.app_secrets where name = 'push_key')),
    timeout_milliseconds := 5000);
exception when others then null;
end $$;
revoke all on function public.staff_alert(jsonb) from public, anon, authenticated;

create or replace function public.trg_staff_alert_order() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.status = 'new' then
    perform public.staff_alert(jsonb_build_object('kind','order','id',new.id,'table_no',new.table_no,'round',new.round,'name',new.customer_name,'online_id',new.online_id));
  end if;
  return new;
end $$;
create or replace function public.trg_staff_alert_call() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  perform public.staff_alert(jsonb_build_object('kind','call','id',new.id,'table_no',new.table_no,'call',new.kind,'amount',new.amount));
  return new;
end $$;
create or replace function public.trg_staff_alert_online() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  perform public.staff_alert(jsonb_build_object('kind','online','id',new.id,'okind',new.kind,'name',new.name,'amount',new.total));
  return new;
end $$;
revoke all on function public.trg_staff_alert_order(), public.trg_staff_alert_call(), public.trg_staff_alert_online() from public, anon, authenticated;
drop trigger if exists staff_alert_order on public.orders;
create trigger staff_alert_order after insert on public.orders for each row execute function public.trg_staff_alert_order();
drop trigger if exists staff_alert_call on public.calls;
create trigger staff_alert_call after insert on public.calls for each row execute function public.trg_staff_alert_call();
drop trigger if exists staff_alert_online on public.online_orders;
create trigger staff_alert_online after insert on public.online_orders for each row execute function public.trg_staff_alert_online();
