-- 014: staff and owner log in with a code only (separate staff app); removing staff keeps their history.

-- ---------- removing staff never deletes history ----------
alter table public.staff add column if not exists active boolean not null default true;

create or replace function public.my_role() returns text
language sql stable security definer set search_path = '' as $$
  select role from public.staff where user_id = (select auth.uid()) and active
$$;

create or replace function public.is_staff() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists(select 1 from public.staff where user_id = (select auth.uid()) and active)
$$;

create or replace function public.remove_staff(p_user uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.require_role(array['owner']);
  update public.staff set active = false where user_id = p_user and role <> 'owner';
  update public.staff_invites set revoked = true where used_by = p_user or target_user = p_user;
end $$;

-- ---------- login codes ----------
-- A joining code becomes that person's login code after first use (same code works on a new phone).
-- "New login code" replaces it: the old code stops working.
alter table public.staff_invites add column if not exists target_user uuid references public.staff(user_id) on delete set null;

create or replace function public.create_login_code(p_user uuid) returns text
language plpgsql security definer set search_path = '' as $$
declare s public.staff; v text := '';
  abc text := 'ABCDEFGHJKMNPQRSTUVWXYZ23456789'; i int;
begin
  perform public.require_role(array['owner']);
  select * into s from public.staff where user_id = p_user and active;
  if not found then raise exception 'Staff not found'; end if;
  for i in 1..10 loop v := v || substr(abc, 1 + floor(random() * length(abc))::int, 1); end loop;
  update public.staff_invites set revoked = true where (used_by = p_user or target_user = p_user) and not revoked;
  insert into public.staff_invites(code_hash, role, name, target_user) values (public.code_hash(v), s.role, s.name, p_user);
  return v;
end $$;

-- new joining codes: 10 characters, no look-alike letters
create or replace function public.create_staff_invite(p_role text, p_name text) returns text
language plpgsql security definer set search_path = '' as $$
declare v text := ''; abc text := 'ABCDEFGHJKMNPQRSTUVWXYZ23456789'; i int;
begin
  perform public.require_role(array['owner']);
  if p_role not in ('manager','kitchen','waiter') then raise exception 'Choose manager, kitchen or waiter'; end if;
  if char_length(trim(coalesce(p_name, ''))) < 1 then raise exception 'Enter the staff name'; end if;
  for i in 1..10 loop v := v || substr(abc, 1 + floor(random() * length(abc))::int, 1); end loop;
  insert into public.staff_invites(code_hash, role, name) values (public.code_hash(v), p_role, trim(p_name));
  return v;
end $$;

-- failed code attempts (rate limit, used by the staff-login function)
create table if not exists public.login_fails (
  id bigint generated always as identity primary key,
  ip text not null,
  at timestamptz not null default now()
);
create index if not exists login_fails_ip_idx on public.login_fails(ip, at desc);
alter table public.login_fails enable row level security;
revoke all on public.login_fails from anon, authenticated;

-- history views include removed staff only when they have data in the range
create or replace function public.attendance_report(p_from date, p_to date) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare r jsonb;
begin
  perform public.require_role(array['owner','manager']);
  if p_to < p_from or p_to - p_from > 92 then raise exception 'Choose up to 3 months'; end if;
  select coalesce(jsonb_agg(x order by x.role_order, x.name), '[]'::jsonb) into r from (
    select s.user_id, s.name || case when s.active then '' else ' (removed)' end name, s.role, case s.role when 'owner' then 0 when 'manager' then 1 when 'kitchen' then 2 else 3 end role_order,
      (select count(distinct a.work_date) from public.attendance a where a.user_id = s.user_id and a.work_date between p_from and p_to) days,
      (select round(coalesce(sum(extract(epoch from (coalesce(a.clock_out, now()) - a.clock_in))), 0) / 3600.0, 1) from public.attendance a where a.user_id = s.user_id and a.work_date between p_from and p_to) hours,
      (select count(*) from public.leaves l where l.user_id = s.user_id and l.status = 'approved' and l.kind in ('leave','sick') and l.leave_date between p_from and p_to) leaves,
      (select count(*) from public.leaves l where l.user_id = s.user_id and l.status = 'approved' and l.kind = 'half_day' and l.leave_date between p_from and p_to) half_days,
      (select count(*) from public.leaves l where l.user_id = s.user_id and l.status = 'approved' and l.kind = 'weekly_off' and l.leave_date between p_from and p_to) weekly_off,
      (select count(*) from public.leaves l where l.user_id = s.user_id and l.status = 'approved' and l.kind = 'absent' and l.leave_date between p_from and p_to) absent,
      (select a.clock_in from public.attendance a where a.user_id = s.user_id and a.clock_out is null limit 1) on_duty_since,
      (select count(*) from public.attendance a where a.user_id = s.user_id and a.clock_out is null and a.clock_in < now() - interval '16 hours') stuck
    from public.staff s
    where s.active or exists(select 1 from public.attendance a where a.user_id = s.user_id and a.work_date between p_from and p_to)) x;
  return r;
end $$;

do $$ declare def text; begin
  def := pg_get_functiondef('public.payroll(date)'::regprocedure);
  if def not like '%s.active or%' then
    def := replace(def, 'from public.staff s left join public.staff_pay p using (user_id) where s.role <> ''owner''',
      'from public.staff s left join public.staff_pay p using (user_id) where s.role <> ''owner'' and (s.active or exists(select 1 from public.attendance a0 where a0.user_id = s.user_id and a0.work_date between m0 and m1) or exists(select 1 from public.salary_payments sp0 where sp0.user_id = s.user_id and sp0.month = m0))');
    execute def;
  end if;
end $$;

revoke all on function public.create_login_code(uuid) from public, anon;
grant execute on function public.create_login_code(uuid) to authenticated;
