-- 012: staff attendance. Clock in/out from inside the restaurant (location checked, server time),
--      leave requests and approvals, owner corrections, monthly report.

alter table public.settings add column if not exists attendance_radius_m int not null default 200 check (attendance_radius_m between 50 and 2000);

create table if not exists public.attendance (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.staff(user_id) on delete cascade,
  work_date date not null,
  clock_in timestamptz not null,
  clock_out timestamptz,
  in_m int, out_m int,
  note text check (note is null or char_length(note) <= 200),
  edited_by text,
  created_at timestamptz not null default now(),
  check (clock_out is null or clock_out > clock_in)
);
create index if not exists attendance_user_date_idx on public.attendance(user_id, work_date desc);
create unique index if not exists attendance_one_open_idx on public.attendance(user_id) where clock_out is null;

create table if not exists public.leaves (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.staff(user_id) on delete cascade,
  leave_date date not null,
  kind text not null check (kind in ('leave','sick','half_day','weekly_off','absent')),
  status text not null default 'pending' check (status in ('pending','approved','rejected')),
  note text check (note is null or char_length(note) <= 200),
  decided_by text,
  created_at timestamptz not null default now(),
  unique (user_id, leave_date)
);

alter table public.attendance enable row level security;
alter table public.leaves enable row level security;
create policy "see attendance" on public.attendance for select to authenticated
  using ((select public.my_role()) in ('owner','manager') or user_id = (select auth.uid()));
create policy "see leaves" on public.leaves for select to authenticated
  using ((select public.my_role()) in ('owner','manager') or user_id = (select auth.uid()));

create or replace function public.ist_today() returns date language sql stable set search_path = '' as $$ select (now() at time zone 'Asia/Kolkata')::date $$;

-- ---------- staff ----------
create or replace function public.clock_in(p_lat numeric, p_lng numeric) returns timestamptz
language plpgsql security definer set search_path = '' as $$
declare v_uid uuid := (select auth.uid()); s public.settings; v_m int; v_at timestamptz := now();
begin
  perform public.require_role(array['manager','kitchen','waiter','owner']);
  if exists(select 1 from public.attendance where user_id = v_uid and clock_out is null) then raise exception 'You are already clocked in'; end if;
  if p_lat is null or p_lng is null then raise exception 'Please allow location to clock in'; end if;
  select * into s from public.settings where id = 1;
  v_m := round(public.km_between(s.shop_lat, s.shop_lng, p_lat, p_lng) * 1000);
  if v_m > s.attendance_radius_m then raise exception 'You are % m away. Clock in from inside the restaurant.', v_m; end if;
  insert into public.attendance(user_id, work_date, clock_in, in_m) values (v_uid, (v_at at time zone 'Asia/Kolkata')::date, v_at, v_m);
  return v_at;
end $$;

create or replace function public.clock_out(p_lat numeric, p_lng numeric) returns numeric
language plpgsql security definer set search_path = '' as $$
declare v_uid uuid := (select auth.uid()); s public.settings; a public.attendance; v_m int;
begin
  perform public.require_role(array['manager','kitchen','waiter','owner']);
  select * into a from public.attendance where user_id = v_uid and clock_out is null for update;
  if not found then raise exception 'You are not clocked in'; end if;
  select * into s from public.settings where id = 1;
  if p_lat is not null and p_lng is not null then v_m := round(public.km_between(s.shop_lat, s.shop_lng, p_lat, p_lng) * 1000); end if;
  update public.attendance set clock_out = greatest(now(), a.clock_in + interval '1 minute'), out_m = v_m where id = a.id;
  return round(extract(epoch from (greatest(now(), a.clock_in + interval '1 minute') - a.clock_in)) / 3600.0, 2);
end $$;

create or replace function public.request_leave(p_date date, p_kind text, p_note text default null) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.require_role(array['manager','kitchen','waiter']);
  if p_kind not in ('leave','sick','half_day') then raise exception 'Choose leave, sick or half day'; end if;
  if p_date is null or p_date < public.ist_today() - 7 or p_date > public.ist_today() + 60 then raise exception 'Choose a date within the next 60 days'; end if;
  insert into public.leaves(user_id, leave_date, kind, note) values ((select auth.uid()), p_date, p_kind, left(nullif(trim(coalesce(p_note, '')), ''), 200))
  on conflict (user_id, leave_date) do update set kind = excluded.kind, note = excluded.note, status = 'pending', decided_by = null
  where public.leaves.status <> 'approved';
end $$;

-- ---------- owner / manager ----------
create or replace function public.decide_leave(p_id bigint, p_status text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.require_role(array['owner','manager']);
  if p_status not in ('approved','rejected') then raise exception 'Invalid'; end if;
  update public.leaves set status = p_status, decided_by = public.actor_name()
  where id = p_id and (user_id <> (select auth.uid()));
  if not found then raise exception 'Leave not found (you cannot approve your own leave)'; end if;
end $$;

-- mark a day for someone: leave / sick / half day / weekly off / absent, or 'clear' to remove
create or replace function public.mark_day(p_user uuid, p_date date, p_kind text, p_note text default null) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.require_role(array['owner','manager']);
  if p_user = (select auth.uid()) and public.my_role() <> 'owner' then raise exception 'You cannot mark your own attendance'; end if;
  if not exists(select 1 from public.staff where user_id = p_user) then raise exception 'Staff not found'; end if;
  if p_kind = 'clear' then delete from public.leaves where user_id = p_user and leave_date = p_date; return; end if;
  if p_kind not in ('leave','sick','half_day','weekly_off','absent') then raise exception 'Invalid'; end if;
  insert into public.leaves(user_id, leave_date, kind, status, note, decided_by) values (p_user, p_date, p_kind, 'approved', left(nullif(trim(coalesce(p_note, '')), ''), 200), public.actor_name())
  on conflict (user_id, leave_date) do update set kind = excluded.kind, status = 'approved', note = excluded.note, decided_by = excluded.decided_by;
end $$;

-- owner only: fix a shift (forgot to clock out, wrong time) or add a missed one; p_id null = add
create or replace function public.save_shift(p_id bigint, p_user uuid, p_in timestamptz, p_out timestamptz, p_note text default null) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.require_role(array['owner']);
  if p_in is null or p_out is null or p_out <= p_in then raise exception 'Out time must be after in time'; end if;
  if p_out - p_in > interval '16 hours' then raise exception 'A shift cannot be longer than 16 hours'; end if;
  if p_id is null then
    insert into public.attendance(user_id, work_date, clock_in, clock_out, note, edited_by)
    values (p_user, (p_in at time zone 'Asia/Kolkata')::date, p_in, p_out, coalesce(nullif(trim(coalesce(p_note, '')), ''), 'Added by owner'), public.actor_name());
  else
    update public.attendance set clock_in = p_in, clock_out = p_out, work_date = (p_in at time zone 'Asia/Kolkata')::date,
      note = coalesce(nullif(trim(coalesce(p_note, '')), ''), note, 'Corrected by owner'), edited_by = public.actor_name() where id = p_id;
    if not found then raise exception 'Shift not found'; end if;
  end if;
end $$;

create or replace function public.delete_shift(p_id bigint) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.require_role(array['owner']);
  delete from public.attendance where id = p_id;
end $$;

-- monthly (or any range) summary per staff member
create or replace function public.attendance_report(p_from date, p_to date) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare r jsonb;
begin
  perform public.require_role(array['owner','manager']);
  if p_to < p_from or p_to - p_from > 92 then raise exception 'Choose up to 3 months'; end if;
  select coalesce(jsonb_agg(x order by x.role_order, x.name), '[]'::jsonb) into r from (
    select s.user_id, s.name, s.role, case s.role when 'owner' then 0 when 'manager' then 1 when 'kitchen' then 2 else 3 end role_order,
      (select count(distinct a.work_date) from public.attendance a where a.user_id = s.user_id and a.work_date between p_from and p_to) days,
      (select round(coalesce(sum(extract(epoch from (coalesce(a.clock_out, now()) - a.clock_in))), 0) / 3600.0, 1) from public.attendance a where a.user_id = s.user_id and a.work_date between p_from and p_to) hours,
      (select count(*) from public.leaves l where l.user_id = s.user_id and l.status = 'approved' and l.kind in ('leave','sick') and l.leave_date between p_from and p_to) leaves,
      (select count(*) from public.leaves l where l.user_id = s.user_id and l.status = 'approved' and l.kind = 'half_day' and l.leave_date between p_from and p_to) half_days,
      (select count(*) from public.leaves l where l.user_id = s.user_id and l.status = 'approved' and l.kind = 'weekly_off' and l.leave_date between p_from and p_to) weekly_off,
      (select count(*) from public.leaves l where l.user_id = s.user_id and l.status = 'approved' and l.kind = 'absent' and l.leave_date between p_from and p_to) absent,
      (select a.clock_in from public.attendance a where a.user_id = s.user_id and a.clock_out is null limit 1) on_duty_since,
      (select count(*) from public.attendance a where a.user_id = s.user_id and a.clock_out is null and a.clock_in < now() - interval '16 hours') stuck
    from public.staff s) x;
  return r;
end $$;

revoke all on function public.clock_in(numeric,numeric), public.clock_out(numeric,numeric), public.request_leave(date,text,text), public.decide_leave(bigint,text),
  public.mark_day(uuid,date,text,text), public.save_shift(bigint,uuid,timestamptz,timestamptz,text), public.delete_shift(bigint), public.attendance_report(date,date) from public, anon;
grant execute on function public.clock_in(numeric,numeric), public.clock_out(numeric,numeric), public.request_leave(date,text,text), public.decide_leave(bigint,text),
  public.mark_day(uuid,date,text,text), public.save_shift(bigint,uuid,timestamptz,timestamptz,text), public.delete_shift(bigint), public.attendance_report(date,date) to authenticated;

do $$ begin
  begin alter publication supabase_realtime add table public.attendance; exception when duplicate_object then null; end;
  begin alter publication supabase_realtime add table public.leaves; exception when duplicate_object then null; end;
end $$;
