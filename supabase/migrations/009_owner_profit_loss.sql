-- 009: profit & loss for the owner only. Every money figure (sales history, dealer hisaab,
--      purchase rates, expenses, stock value) is visible to the owner and nobody else.

-- ---------- 1. Lock money data to the owner ----------
-- Sales history
drop policy if exists "managers see payments" on public.payments;
create policy "owner sees payments" on public.payments for select to authenticated using ((select public.my_role()) = 'owner');
-- Paid order history: other staff see only running (unpaid) orders they need for kitchen and floor
drop policy if exists "staff see orders" on public.orders;
create policy "staff see orders" on public.orders for select to authenticated
  using ((select public.is_staff()) and ((select public.my_role()) = 'owner' or not paid));
drop policy if exists "staff see order items" on public.order_items;
create policy "staff see order items" on public.order_items for select to authenticated
  using ((select public.is_staff()) and ((select public.my_role()) = 'owner'
         or exists(select 1 from public.orders o where o.id = order_id and not o.paid)));
-- Dealers, bills, payments to dealers, stock value history
drop policy if exists "managers see suppliers" on public.suppliers;
drop policy if exists "managers add suppliers" on public.suppliers;
drop policy if exists "managers edit suppliers" on public.suppliers;
create policy "owner sees suppliers" on public.suppliers for select to authenticated using ((select public.my_role()) = 'owner');
create policy "owner adds suppliers" on public.suppliers for insert to authenticated with check ((select public.my_role()) = 'owner');
create policy "owner edits suppliers" on public.suppliers for update to authenticated using ((select public.my_role()) = 'owner') with check ((select public.my_role()) = 'owner');
drop policy if exists "managers see purchases" on public.purchases;
create policy "owner sees purchases" on public.purchases for select to authenticated using ((select public.my_role()) = 'owner');
drop policy if exists "managers see purchase items" on public.purchase_items;
create policy "owner sees purchase items" on public.purchase_items for select to authenticated using ((select public.my_role()) = 'owner');
drop policy if exists "managers see dealer payments" on public.supplier_payments;
create policy "owner sees dealer payments" on public.supplier_payments for select to authenticated using ((select public.my_role()) = 'owner');
drop policy if exists "managers see stock moves" on public.stock_moves;
create policy "owner sees stock moves" on public.stock_moves for select to authenticated using ((select public.my_role()) = 'owner');
-- Offer discount totals
drop policy if exists "owner sees redemptions" on public.offer_redemptions;
create policy "owner sees redemptions" on public.offer_redemptions for select to authenticated using ((select public.my_role()) = 'owner');
-- Purchase rate of stock: hidden column; owner reads it through owner_stock_prices()
revoke select on public.stock_items from anon, authenticated;
grant select (id, name_en, name_hi, unit, qty, low_at, updated_at) on public.stock_items to authenticated;

create or replace function public.owner_stock_prices() returns table(id bigint, last_price numeric)
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.require_role(array['owner']);
  return query select s.id, s.last_price from public.stock_items s;
end $$;

-- Dealer bills and payments: owner only from now on
do $$ declare f text; begin
  foreach f in array array['record_purchase','record_supplier_payment'] loop
    execute (select replace(pg_get_functiondef(p.oid), 'require_role(array[''owner'',''manager''])', 'require_role(array[''owner''])')
             from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = f);
  end loop;
end $$;

-- ---------- 2. Expenses ----------
create table if not exists public.expenses (
  id bigint generated always as identity primary key,
  spent_on date not null default (now() at time zone 'Asia/Kolkata')::date,
  category text not null check (category in ('rent','salary','electricity','gas','water','internet','marketing','maintenance','packaging','cleaning','commission','tax','other')),
  amount numeric(12,2) not null check (amount > 0),
  method text not null check (method in ('cash','upi','bank','cheque')),
  note text check (note is null or char_length(note) <= 300),
  voided boolean not null default false,
  created_by text,
  created_at timestamptz not null default now()
);
create index if not exists expenses_spent_on_idx on public.expenses(spent_on);
alter table public.expenses enable row level security;
create policy "owner sees expenses" on public.expenses for select to authenticated using ((select public.my_role()) = 'owner');

create or replace function public.record_expense(p_date date, p_category text, p_amount numeric, p_method text, p_note text default null)
returns bigint language plpgsql security definer set search_path = '' as $$
declare v_id bigint; v_today date := (now() at time zone 'Asia/Kolkata')::date;
begin
  perform public.require_role(array['owner']);
  if coalesce(p_amount, 0) <= 0 or p_amount > 10000000 then raise exception 'Enter the amount'; end if;
  if p_method not in ('cash','upi','bank','cheque') then raise exception 'Choose how you paid'; end if;
  if p_date is not null and (p_date > v_today + 1 or p_date < v_today - 400) then raise exception 'Check the date'; end if;
  insert into public.expenses(spent_on, category, amount, method, note, created_by)
  values (coalesce(p_date, v_today), p_category, round(p_amount, 2), p_method, nullif(trim(coalesce(p_note, '')), ''), public.actor_name())
  returning id into v_id;
  return v_id;
end $$;

create or replace function public.void_expense(p_id bigint) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.require_role(array['owner']);
  update public.expenses set voided = true where id = p_id and not voided;
  if not found then raise exception 'Expense not found or already cancelled'; end if;
end $$;

-- ---------- 3. Profit & loss report ----------
-- Net profit = sales collected (after discounts and points) - dealer bills (by bill date) - expenses.
create or replace function public.owner_report(p_from date, p_to date) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_from date := coalesce(p_from, (now() at time zone 'Asia/Kolkata')::date); v_to date := coalesce(p_to, v_from); r jsonb;
begin
  perform public.require_role(array['owner']);
  if v_to < v_from then raise exception 'From date must be before To date'; end if;
  if v_to - v_from > 400 then raise exception 'Choose up to 400 days'; end if;
  with d as (select generate_series(v_from, v_to, interval '1 day')::date as d),
  pay as (select (created_at at time zone 'Asia/Kolkata')::date d, count(*) bills, sum(total) sales, sum(coalesce(subtotal, total)) gross,
                 sum(coalesce(discount, 0)) discount, sum(coalesce(points_used, 0)) points,
                 sum(total) filter (where method = 'upi') upi, sum(total) filter (where method <> 'upi') cash
          from public.payments where (created_at at time zone 'Asia/Kolkata')::date between v_from and v_to group by 1),
  pur as (select bill_date d, sum(total) purchases from public.purchases where not voided and bill_date between v_from and v_to group by 1),
  exp as (select spent_on d, sum(amount) expenses from public.expenses where not voided and spent_on between v_from and v_to group by 1),
  wst as (select (created_at at time zone 'Asia/Kolkata')::date d, sum(value) filter (where kind = 'wastage') wastage, sum(value) filter (where kind = 'count' and change < 0) shortage
          from public.stock_moves where (created_at at time zone 'Asia/Kolkata')::date between v_from and v_to group by 1),
  days as (select d.d, coalesce(pay.bills, 0) bills, coalesce(pay.sales, 0) sales, coalesce(pay.gross, 0) gross, coalesce(pay.discount, 0) discount, coalesce(pay.points, 0) points,
                  coalesce(pay.upi, 0) upi, coalesce(pay.cash, 0) cash, coalesce(pur.purchases, 0) purchases, coalesce(exp.expenses, 0) expenses,
                  coalesce(wst.wastage, 0) wastage, coalesce(wst.shortage, 0) shortage,
                  coalesce(pay.sales, 0) - coalesce(pur.purchases, 0) - coalesce(exp.expenses, 0) profit
           from d left join pay using (d) left join pur using (d) left join exp using (d) left join wst using (d)),
  months as (select to_char(m, 'YYYY-MM') m,
               coalesce((select count(*) from public.payments where date_trunc('month', created_at at time zone 'Asia/Kolkata') = m), 0) bills,
               coalesce((select sum(total) from public.payments where date_trunc('month', created_at at time zone 'Asia/Kolkata') = m), 0) sales,
               coalesce((select sum(total) from public.purchases where not voided and date_trunc('month', bill_date) = m), 0) purchases,
               coalesce((select sum(amount) from public.expenses where not voided and date_trunc('month', spent_on) = m), 0) expenses
             from generate_series(date_trunc('month', (now() at time zone 'Asia/Kolkata')::date) - interval '11 months', date_trunc('month', (now() at time zone 'Asia/Kolkata')::date), interval '1 month') m)
  select jsonb_build_object(
    'from', v_from, 'to', v_to,
    'days', (select jsonb_agg(to_jsonb(days) order by d) from days),
    'totals', (select jsonb_build_object('bills', sum(bills), 'sales', sum(sales), 'gross', sum(gross), 'discount', sum(discount), 'points', sum(points),
               'upi', sum(upi), 'cash', sum(cash), 'purchases', sum(purchases), 'expenses', sum(expenses), 'wastage', sum(wastage), 'shortage', sum(shortage), 'profit', sum(profit)) from days),
    'exp_by_cat', coalesce((select jsonb_object_agg(category, amt) from (select category, sum(amount) amt from public.expenses where not voided and spent_on between v_from and v_to group by category) x), '{}'::jsonb),
    'top_items', coalesce((select jsonb_agg(x order by revenue desc) from (
        select i->>'item_id' item_id, sum((i->>'qty')::int) qty, sum((i->>'qty')::int * (i->>'price')::int) revenue
        from public.payments p, jsonb_array_elements(p.items) i
        where (p.created_at at time zone 'Asia/Kolkata')::date between v_from and v_to group by 1 order by 3 desc limit 10) x), '[]'::jsonb),
    'cash_counter', jsonb_build_object(
        'cash_sales', coalesce((select sum(total) from public.payments where method <> 'upi' and (created_at at time zone 'Asia/Kolkata')::date between v_from and v_to), 0),
        'cash_expenses', coalesce((select sum(amount) from public.expenses where not voided and method = 'cash' and spent_on between v_from and v_to), 0),
        'cash_dealers', coalesce((select sum(amount) from public.supplier_payments where not voided and method = 'cash' and paid_on between v_from and v_to), 0)),
    'months', (select jsonb_agg(jsonb_build_object('m', m, 'bills', bills, 'sales', sales, 'purchases', purchases, 'expenses', expenses, 'profit', sales - purchases - expenses) order by m) from months),
    'stock_value', coalesce((select sum(qty * last_price) from public.stock_items), 0),
    'dealer_due', coalesce((select sum(total) from public.purchases where not voided), 0) - coalesce((select sum(amount) from public.supplier_payments where not voided), 0)
  ) into r;
  return r;
end $$;

revoke all on function public.owner_stock_prices(), public.record_expense(date,text,numeric,text,text), public.void_expense(bigint), public.owner_report(date,date) from public, anon;
grant execute on function public.owner_stock_prices(), public.record_expense(date,text,numeric,text,text), public.void_expense(bigint), public.owner_report(date,date) to authenticated;
