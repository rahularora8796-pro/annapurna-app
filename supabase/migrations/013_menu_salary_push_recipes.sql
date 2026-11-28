-- 013: menu editor, salary from attendance, push notifications, recipes with automatic stock deduction.

-- ================= 1. Menu editor =================
alter table public.menu_items add column if not exists archived boolean not null default false;
drop policy if exists "owner adds menu" on public.menu_items;
create policy "owner adds menu" on public.menu_items for insert to authenticated with check ((select public.my_role()) in ('owner','manager'));
drop policy if exists "owner adds categories" on public.categories;
drop policy if exists "owner edits categories" on public.categories;
create policy "owner adds categories" on public.categories for insert to authenticated with check ((select public.my_role()) in ('owner','manager'));
create policy "owner edits categories" on public.categories for update to authenticated using ((select public.my_role()) in ('owner','manager')) with check ((select public.my_role()) in ('owner','manager'));

create or replace function public.add_menu_item(p_category text, p_name_en text, p_name_hi text, p_price int, p_jain int default 0) returns text
language plpgsql security definer set search_path = '' as $$
declare c public.categories; v_id text; n int;
begin
  perform public.require_role(array['owner','manager']);
  select * into c from public.categories where id = p_category;
  if not found then raise exception 'Choose a category'; end if;
  if char_length(trim(coalesce(p_name_en, ''))) < 2 then raise exception 'Enter the dish name'; end if;
  if p_price is null or p_price < 1 or p_price > 100000 then raise exception 'Enter the price'; end if;
  select coalesce(max(nullif(regexp_replace(id, '^' || c.id, ''), '')::int), -1) + 1 into n from public.menu_items where id ~ ('^' || c.id || '[0-9]+$');
  v_id := c.id || n;
  insert into public.menu_items(id, category_id, name_en, name_hi, price, jain, station, available, sort)
  values (v_id, c.id, trim(p_name_en), coalesce(nullif(trim(coalesce(p_name_hi, '')), ''), trim(p_name_en)), p_price, case when p_jain in (0,1,2) then p_jain else 0 end, c.station, true,
          coalesce((select max(sort) from public.menu_items where category_id = c.id), 0) + 1);
  return v_id;
end $$;

create or replace function public.add_category(p_name_en text, p_name_hi text, p_station text) returns text
language plpgsql security definer set search_path = '' as $$
declare v_id text := lower(regexp_replace(coalesce(p_name_en, ''), '[^A-Za-z]', '', 'g'));
begin
  perform public.require_role(array['owner','manager']);
  if char_length(v_id) < 2 then raise exception 'Enter the category name in English'; end if;
  if p_station not in ('hot','sp','bev') then raise exception 'Choose the kitchen station'; end if;
  v_id := left(v_id, 12);
  while exists(select 1 from public.categories where id = v_id) loop v_id := left(v_id, 10) || floor(random() * 90 + 10)::int; end loop;
  insert into public.categories(id, name_en, name_hi, station, sort)
  values (v_id, trim(p_name_en), coalesce(nullif(trim(coalesce(p_name_hi, '')), ''), trim(p_name_en)), p_station, coalesce((select max(sort) from public.categories), 0) + 1);
  return v_id;
end $$;

-- remove from menu (kept for old bills) / bring back
create or replace function public.archive_menu_item(p_id text, p_archived boolean) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.require_role(array['owner','manager']);
  update public.menu_items set archived = p_archived, available = not p_archived where id = p_id;
end $$;

-- ================= 2. Salary (owner only) =================
create table if not exists public.staff_pay (
  user_id uuid primary key references public.staff(user_id) on delete cascade,
  pay_type text not null check (pay_type in ('monthly','daily','hourly')),
  amount numeric(12,2) not null check (amount >= 0),
  paid_leaves int not null default 2 check (paid_leaves between 0 and 31),
  updated_at timestamptz not null default now()
);
create table if not exists public.salary_payments (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.staff(user_id) on delete cascade,
  month date not null,
  kind text not null check (kind in ('advance','salary','bonus')),
  amount numeric(12,2) not null check (amount > 0),
  method text not null check (method in ('cash','upi','bank','cheque')),
  note text check (note is null or char_length(note) <= 200),
  expense_id bigint references public.expenses(id),
  voided boolean not null default false,
  created_by text,
  created_at timestamptz not null default now()
);
alter table public.staff_pay enable row level security;
alter table public.salary_payments enable row level security;
create policy "owner sees pay" on public.staff_pay for select to authenticated using ((select public.my_role()) = 'owner');
create policy "owner sees salary payments" on public.salary_payments for select to authenticated using ((select public.my_role()) = 'owner');

create or replace function public.set_staff_pay(p_user uuid, p_type text, p_amount numeric, p_paid_leaves int) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.require_role(array['owner']);
  if not exists(select 1 from public.staff where user_id = p_user) then raise exception 'Staff not found'; end if;
  if p_type not in ('monthly','daily','hourly') then raise exception 'Choose monthly, daily or hourly'; end if;
  if p_amount is null or p_amount < 0 or p_amount > 10000000 then raise exception 'Enter the pay amount'; end if;
  insert into public.staff_pay(user_id, pay_type, amount, paid_leaves) values (p_user, p_type, round(p_amount, 2), greatest(0, least(31, coalesce(p_paid_leaves, 0))))
  on conflict (user_id) do update set pay_type = excluded.pay_type, amount = excluded.amount, paid_leaves = excluded.paid_leaves, updated_at = now();
end $$;

-- Payroll for a month. Days with no attendance and no leave / weekly-off mark count as absent.
-- monthly: salary / days in month per day; paid leaves up to the allowance; weekly offs are paid.
-- daily: rate x days worked (half day = half).  hourly: rate x hours.
create or replace function public.payroll(p_month date) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare m0 date := date_trunc('month', p_month)::date; m1 date := (date_trunc('month', p_month) + interval '1 month - 1 day')::date;
  v_basis_end date; r jsonb;
begin
  perform public.require_role(array['owner']);
  v_basis_end := least(m1, public.ist_today());
  if v_basis_end < m0 then v_basis_end := m0 - 1; end if;
  with st as (select s.user_id, s.name, s.role, p.pay_type, p.amount, coalesce(p.paid_leaves, 0) paid_leaves from public.staff s left join public.staff_pay p using (user_id) where s.role <> 'owner'),
  calc as (
    select st.*, (m1 - m0 + 1) dim, greatest(v_basis_end - m0 + 1, 0) basis,
      (select count(distinct a.work_date) from public.attendance a where a.user_id = st.user_id and a.work_date between m0 and v_basis_end) worked,
      (select coalesce(sum(extract(epoch from (coalesce(a.clock_out, now()) - a.clock_in))), 0) / 3600.0 from public.attendance a where a.user_id = st.user_id and a.work_date between m0 and v_basis_end) hours,
      (select count(*) from public.leaves l where l.user_id = st.user_id and l.status = 'approved' and l.kind in ('leave','sick') and l.leave_date between m0 and v_basis_end) leaves,
      (select count(*) from public.leaves l where l.user_id = st.user_id and l.status = 'approved' and l.kind = 'half_day' and l.leave_date between m0 and v_basis_end) half_days,
      (select count(*) from public.leaves l where l.user_id = st.user_id and l.status = 'approved' and l.kind = 'weekly_off' and l.leave_date between m0 and v_basis_end) weekly_off,
      (select count(*) from public.leaves l where l.user_id = st.user_id and l.status = 'approved' and l.kind = 'absent' and l.leave_date between m0 and v_basis_end) absent,
      (select count(*) from generate_series(m0, v_basis_end, interval '1 day') g(d)
         where not exists(select 1 from public.attendance a where a.user_id = st.user_id and a.work_date = g.d::date)
           and not exists(select 1 from public.leaves l where l.user_id = st.user_id and l.status = 'approved' and l.leave_date = g.d::date)) unmarked,
      (select coalesce(sum(amount), 0) from public.salary_payments sp where sp.user_id = st.user_id and sp.month = m0 and not sp.voided and sp.kind = 'advance') advances,
      (select coalesce(sum(amount), 0) from public.salary_payments sp where sp.user_id = st.user_id and sp.month = m0 and not sp.voided and sp.kind = 'salary') paid,
      (select coalesce(sum(amount), 0) from public.salary_payments sp where sp.user_id = st.user_id and sp.month = m0 and not sp.voided and sp.kind = 'bonus') bonus
    from st),
  pay as (
    select calc.*, least(leaves, paid_leaves) paid_leave_used, greatest(leaves - paid_leaves, 0) unpaid_leaves,
      case pay_type
        when 'monthly' then round(amount / dim * greatest(basis - (absent + unmarked + greatest(leaves - paid_leaves, 0) + 0.5 * half_days), 0), 0)
        when 'daily' then round(amount * greatest(worked - 0.5 * half_days, 0), 0)
        when 'hourly' then round(amount * hours, 0)
        else null end gross
    from calc)
  select coalesce(jsonb_agg(jsonb_build_object('user_id', user_id, 'name', name, 'role', role, 'pay_type', pay_type, 'amount', amount, 'paid_leaves', paid_leaves,
    'days_in_month', dim, 'basis_days', basis, 'worked', worked, 'hours', round(hours::numeric, 1), 'leaves', leaves, 'paid_leave_used', paid_leave_used, 'unpaid_leaves', unpaid_leaves,
    'half_days', half_days, 'weekly_off', weekly_off, 'absent', absent, 'unmarked', unmarked, 'gross', gross, 'advances', advances, 'paid', paid, 'bonus', bonus,
    'due', case when gross is null then null else gross - advances - paid end) order by case role when 'manager' then 1 when 'kitchen' then 2 else 3 end, name), '[]'::jsonb)
  into r from pay;
  return jsonb_build_object('month', m0, 'until', v_basis_end, 'staff', r);
end $$;

-- Pay advance / salary / bonus: also saved as a Salary expense so profit & loss stays correct
create or replace function public.pay_staff(p_user uuid, p_month date, p_kind text, p_amount numeric, p_method text, p_note text default null) returns bigint
language plpgsql security definer set search_path = '' as $$
declare v_name text; v_exp bigint; v_id bigint; m0 date := date_trunc('month', p_month)::date;
begin
  perform public.require_role(array['owner']);
  select name into v_name from public.staff where user_id = p_user;
  if v_name is null then raise exception 'Staff not found'; end if;
  if p_kind not in ('advance','salary','bonus') then raise exception 'Invalid'; end if;
  v_exp := public.record_expense(public.ist_today(), 'salary', p_amount, p_method,
    initcap(p_kind) || ' ' || to_char(m0, 'Mon YYYY') || ' – ' || v_name || coalesce(' · ' || nullif(trim(coalesce(p_note, '')), ''), ''));
  insert into public.salary_payments(user_id, month, kind, amount, method, note, expense_id, created_by)
  values (p_user, m0, p_kind, round(p_amount, 2), p_method, nullif(trim(coalesce(p_note, '')), ''), v_exp, public.actor_name()) returning id into v_id;
  return v_id;
end $$;

create or replace function public.void_staff_payment(p_id bigint) returns void
language plpgsql security definer set search_path = '' as $$
declare v_exp bigint;
begin
  perform public.require_role(array['owner']);
  update public.salary_payments set voided = true where id = p_id and not voided returning expense_id into v_exp;
  if not found then raise exception 'Payment not found or already cancelled'; end if;
  if v_exp is not null then update public.expenses set voided = true where id = v_exp; end if;
end $$;

-- ================= 3. Push notifications =================
create table if not exists public.app_secrets (name text primary key, value text not null);
alter table public.app_secrets enable row level security;
revoke all on public.app_secrets from anon, authenticated;

create table if not exists public.push_subs (
  id bigint generated always as identity primary key,
  endpoint text not null unique check (char_length(endpoint) <= 1000),
  p256dh text not null check (char_length(p256dh) <= 200),
  auth text not null check (char_length(auth) <= 100),
  phone text,
  customer_id uuid references public.customers(id) on delete set null,
  created_at timestamptz not null default now()
);
create index if not exists push_subs_phone_idx on public.push_subs(phone);
alter table public.push_subs enable row level security;
create policy "owner sees push subs" on public.push_subs for select to authenticated using ((select public.my_role()) = 'owner');

create table if not exists public.push_log (
  id bigint generated always as identity primary key,
  title text, body text, url text, target text, sent int, failed int, created_by text,
  created_at timestamptz not null default now()
);
alter table public.push_log enable row level security;
create policy "owner sees push log" on public.push_log for select to authenticated using ((select public.my_role()) = 'owner');

create or replace function public.save_push_sub(p_endpoint text, p_p256dh text, p_auth text, p_phone text default null) returns void
language plpgsql security definer set search_path = '' as $$
declare v_phone text := nullif(regexp_replace(coalesce(p_phone, ''), '\D', '', 'g'), '');
begin
  if p_endpoint !~ '^https://' then raise exception 'Invalid subscription'; end if;
  if v_phone is not null and v_phone !~ '^[6-9][0-9]{9}$' then v_phone := null; end if;
  insert into public.push_subs(endpoint, p256dh, auth, phone, customer_id)
  values (p_endpoint, p_p256dh, p_auth, v_phone, (select id from public.customers where phone = v_phone))
  on conflict (endpoint) do update set p256dh = excluded.p256dh, auth = excluded.auth,
     phone = coalesce(excluded.phone, public.push_subs.phone), customer_id = coalesce(excluded.customer_id, public.push_subs.customer_id);
end $$;
revoke all on function public.save_push_sub(text,text,text,text) from public;
grant execute on function public.save_push_sub(text,text,text,text) to anon, authenticated;

-- ================= 4. Recipes + automatic stock deduction =================
create table if not exists public.recipes (
  menu_item_id text not null references public.menu_items(id) on delete cascade,
  stock_item_id bigint not null references public.stock_items(id) on delete cascade,
  qty numeric(12,3) not null check (qty > 0),
  primary key (menu_item_id, stock_item_id)
);
alter table public.recipes enable row level security;
create policy "staff see recipes" on public.recipes for select to authenticated using ((select public.is_staff()));

create or replace function public.save_recipe(p_item text, p_rows jsonb) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.require_role(array['owner','manager']);
  if not exists(select 1 from public.menu_items where id = p_item) then raise exception 'Dish not found'; end if;
  if jsonb_typeof(p_rows) <> 'array' or jsonb_array_length(p_rows) > 30 then raise exception 'Invalid recipe'; end if;
  delete from public.recipes where menu_item_id = p_item;
  insert into public.recipes(menu_item_id, stock_item_id, qty)
  select p_item, (e->>'stock_item_id')::bigint, (e->>'qty')::numeric from jsonb_array_elements(p_rows) e
  where (e->>'qty')::numeric > 0 and exists(select 1 from public.stock_items s where s.id = (e->>'stock_item_id')::bigint)
  on conflict (menu_item_id, stock_item_id) do update set qty = excluded.qty;
end $$;

-- owner: food cost per plate for every dish with a recipe
create or replace function public.dish_costs() returns table(menu_item_id text, cost numeric)
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.require_role(array['owner']);
  return query select r.menu_item_id, round(sum(r.qty * s.last_price), 2) from public.recipes r join public.stock_items s on s.id = r.stock_item_id group by r.menu_item_id;
end $$;

alter table public.stock_moves drop constraint if exists stock_moves_kind_check;
alter table public.stock_moves add constraint stock_moves_kind_check check (kind in ('purchase','used','wastage','count','void','sale'));

-- every sale (dine-in bill or online order) takes the recipe quantities out of stock
create or replace function public.deduct_recipe_stock() returns trigger
language plpgsql security definer set search_path = '' as $$
declare r record; v_after numeric(12,3);
begin
  for r in
    select rc.stock_item_id, sum(rc.qty * (i->>'qty')::numeric) need
    from jsonb_array_elements(coalesce(new.items, '[]'::jsonb)) i
    join public.recipes rc on rc.menu_item_id = i->>'item_id'
    group by rc.stock_item_id
  loop
    update public.stock_items set qty = greatest(qty - r.need, 0), updated_at = now() where id = r.stock_item_id returning qty into v_after;
    insert into public.stock_moves(stock_item_id, kind, change, qty_after, value, note, created_by)
    select r.stock_item_id, 'sale', -r.need, v_after, round(r.need * s.last_price, 2), 'Bill ' || new.table_no, 'Auto (recipe)' from public.stock_items s where s.id = r.stock_item_id;
  end loop;
  return new;
end $$;
drop trigger if exists payments_deduct_stock on public.payments;
create trigger payments_deduct_stock after insert on public.payments for each row execute function public.deduct_recipe_stock();
revoke all on function public.deduct_recipe_stock() from public, anon, authenticated;

-- ================= grants =================
revoke all on function public.add_menu_item(text,text,text,int,int), public.add_category(text,text,text), public.archive_menu_item(text,boolean),
  public.set_staff_pay(uuid,text,numeric,int), public.payroll(date), public.pay_staff(uuid,date,text,numeric,text,text), public.void_staff_payment(bigint),
  public.save_recipe(text,jsonb), public.dish_costs() from public, anon;
grant execute on function public.add_menu_item(text,text,text,int,int), public.add_category(text,text,text), public.archive_menu_item(text,boolean),
  public.set_staff_pay(uuid,text,numeric,int), public.payroll(date), public.pay_staff(uuid,date,text,numeric,text,text), public.void_staff_payment(bigint),
  public.save_recipe(text,jsonb), public.dish_costs() to authenticated;
