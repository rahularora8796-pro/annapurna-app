-- 011: staff join codes (no email needed) + customer login with Google.

-- ---------- 1. Staff join codes ----------
create table if not exists public.staff_invites (
  id bigint generated always as identity primary key,
  code_hash text not null unique,
  role text not null check (role in ('owner','manager','kitchen','waiter')),
  name text not null check (char_length(trim(name)) between 1 and 60),
  revoked boolean not null default false,
  used_by uuid, used_at timestamptz,
  created_at timestamptz not null default now()
);
alter table public.staff_invites enable row level security;
create policy "owner sees invites" on public.staff_invites for select to authenticated using ((select public.my_role()) = 'owner');

create or replace function public.code_hash(p text) returns text
language sql immutable set search_path = '' as $$
  select encode(extensions.digest(upper(regexp_replace(coalesce(p, ''), '[^A-Za-z0-9]', '', 'g')), 'sha256'), 'hex')
$$;
revoke all on function public.code_hash(text) from public, anon, authenticated;

-- Owner makes a one-time code for a new staff member. The code is shown once.
create or replace function public.create_staff_invite(p_role text, p_name text) returns text
language plpgsql security definer set search_path = '' as $$
declare v text := upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 8));
begin
  perform public.require_role(array['owner']);
  if p_role not in ('manager','kitchen','waiter') then raise exception 'Choose manager, kitchen or waiter'; end if;
  if char_length(trim(coalesce(p_name, ''))) < 1 then raise exception 'Enter the staff name'; end if;
  insert into public.staff_invites(code_hash, role, name) values (public.code_hash(v), p_role, trim(p_name));
  return v;
end $$;

create or replace function public.revoke_staff_invite(p_id bigint) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.require_role(array['owner']);
  update public.staff_invites set revoked = true where id = p_id and used_by is null;
end $$;

-- Logged-in person enters their code: they become staff with that role.
create or replace function public.join_staff(p_code text) returns text
language plpgsql security definer set search_path = '' as $$
declare v_uid uuid := (select auth.uid()); i public.staff_invites; v_role text;
begin
  if v_uid is null then raise exception 'Log in first'; end if;
  select role into v_role from public.staff where user_id = v_uid;
  if v_role is not null then return v_role; end if;
  select * into i from public.staff_invites where code_hash = public.code_hash(p_code) for update;
  if not found or i.revoked then raise exception 'This code is not valid. Ask the owner for a new one.'; end if;
  if i.used_by is not null then raise exception 'This code has already been used. Ask the owner for a new one.'; end if;
  if i.role = 'owner' and exists(select 1 from public.staff where role = 'owner') then raise exception 'An owner is already set up'; end if;
  insert into public.staff(user_id, name, role) values (v_uid, i.name, i.role);
  update public.staff_invites set used_by = v_uid, used_at = now() where id = i.id;
  return i.role;
end $$;

-- "Make me the owner" is replaced by the owner join code
revoke execute on function public.claim_owner(text) from public, anon, authenticated;

revoke all on function public.create_staff_invite(text,text), public.revoke_staff_invite(bigint), public.join_staff(text) from public, anon;
grant execute on function public.create_staff_invite(text,text), public.revoke_staff_invite(bigint), public.join_staff(text) to authenticated;

-- ---------- 2. Customer login with Google ----------
alter table public.customers add column if not exists auth_id uuid unique;
alter table public.customers add column if not exists email text;
alter table public.settings add column if not exists customer_login text not null default 'off' check (customer_login in ('off','optional','required'));

create or replace function public.require_customer_login() returns void
language plpgsql stable security definer set search_path = '' as $$
begin
  if (select customer_login from public.settings where id = 1) = 'required' and (select auth.uid()) is null then
    raise exception 'Please sign in with Google to continue';
  end if;
end $$;
revoke all on function public.require_customer_login() from public, anon, authenticated;

-- enforce "login required" on ordering and booking when the owner turns it on
do $$
declare f record; def text; pos int;
begin
  for f in select p.oid from pg_proc p join pg_namespace n on n.oid = p.pronamespace
           where n.nspname = 'public' and p.proname in ('place_order','place_online_order','create_booking')
  loop
    def := pg_get_functiondef(f.oid);
    if def like '%require_customer_login%' then continue; end if;
    pos := strpos(def, E'\nbegin');
    if pos = 0 then raise exception 'no begin in %', f.oid; end if;
    execute left(def, pos + 6) || E'\n  perform public.require_customer_login();' || substr(def, pos + 7);
  end loop;
end $$;

-- Signed-in customer links their mobile number (needed for WhatsApp, points, orders)
create or replace function public.link_my_account(p_name text, p_phone text, p_bday_day int default null, p_bday_month int default null, p_source text default null, p_campaign text default null)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_uid uuid := (select auth.uid()); v_phone text := regexp_replace(coalesce(p_phone, ''), '\D', '', 'g'); v_id uuid; v_other uuid;
begin
  if v_uid is null then raise exception 'Sign in first'; end if;
  v_phone := regexp_replace(v_phone, '^91(?=\d{10}$)', '');
  select auth_id into v_other from public.customers where phone = v_phone;
  if v_other is not null and v_other <> v_uid then raise exception 'This mobile number is linked to another account'; end if;
  update public.customers set auth_id = null where auth_id = v_uid and phone <> v_phone;
  v_id := public.upsert_customer(p_name, v_phone, true, p_bday_day, p_bday_month, p_source, p_campaign);
  update public.customers set auth_id = v_uid, email = (select email from auth.users where id = v_uid) where id = v_id;
  return public.my_account();
end $$;

-- Signed-in customer: their profile, points and recent orders
create or replace function public.my_account() returns jsonb
language sql stable security definer set search_path = '' as $$
  select case when c.id is null then null else jsonb_build_object(
    'name', c.name, 'phone', c.phone, 'email', c.email, 'points', c.points, 'visits', c.visits,
    'birthday_day', c.birthday_day, 'birthday_month', c.birthday_month,
    'recent', coalesce((select jsonb_agg(x order by x.at desc) from (
        select p.created_at at, p.total, p.channel from public.payments p where p.phone = c.phone order by p.created_at desc limit 10) x), '[]'::jsonb),
    'active', coalesce((select jsonb_agg(jsonb_build_object('id', o.id, 'token', o.token, 'kind', o.kind, 'status', o.status) order by o.id desc)
        from public.online_orders o where o.phone = c.phone and o.status in ('new','accepted','out')), '[]'::jsonb)) end
  from (select 1) d left join public.customers c on c.auth_id = (select auth.uid())
$$;

revoke all on function public.link_my_account(text,text,int,int,text,text), public.my_account() from public, anon;
grant execute on function public.link_my_account(text,text,int,int,text,text), public.my_account() to authenticated;
