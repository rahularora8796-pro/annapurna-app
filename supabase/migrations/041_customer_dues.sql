-- 041: customer dues (udhaar). A bill can be left fully or partly unpaid; the amount goes on the customer's due
-- account and is collected later in cash or UPI. Reports count only money actually received as Cash / UPI:
-- the sale is counted on the bill's day, a due collected later counts as cash/UPI on the day it is collected.
alter table public.payments add column if not exists due_amount integer not null default 0;

create table if not exists public.dues (
  id bigint generated always as identity primary key,
  phone text not null,
  customer_id uuid,
  name text,
  payment_id bigint,
  amount integer not null,          -- + due added, - due collected
  method text,                      -- for a collection: cash / upi
  note text,
  by_user uuid,
  by_name text,
  created_at timestamptz not null default now()
);
create index if not exists dues_phone_idx on public.dues(phone);
alter table public.dues enable row level security;
drop policy if exists dues_read on public.dues;
create policy dues_read on public.dues for select to authenticated using (public.my_role() in ('owner','manager'));

-- settle a bill: 'cash' / 'upi' as before, or 'due' = nothing received now, whole bill on the customer's due account
create or replace function public.settle_table(p_table text, p_method text, p_phone text default null, p_customer uuid default null)
 returns integer language plpgsql security definer set search_path to ''
as $function$
declare v_items jsonb; v_phone text := nullif(regexp_replace(coalesce(p_phone, ''), '\D', '', 'g'), ''); v_cust uuid := p_customer;
        v_code text; v_use boolean := false; b jsonb; v_total int; v_one boolean; v_pay bigint; v_due int := 0;
begin
  perform public.require_role(array['owner','manager','waiter']);
  if p_method not in ('upi','cash','due') then raise exception 'Invalid method'; end if;
  if p_method = 'due' then perform public.require_role(array['owner','manager']); end if;
  if v_cust is null and v_phone is not null then select id into v_cust from public.customers where phone = v_phone; if v_cust is null then raise exception 'Nothing to settle'; end if; end if;
  if v_cust is not null and v_phone is null then select phone into v_phone from public.customers where id = v_cust; end if;
  v_one := v_cust is not null;
  if not v_one and (select count(distinct customer_id) from public.orders where table_no = p_table and not paid and status <> 'cancelled' and customer_id is not null) > 1 then
    raise exception 'This table has more than one customer. Refresh the app and take each customer''s payment separately.';
  end if;
  if not exists(select 1 from public.orders where not paid and status <> 'cancelled' and online_id is null
                 and (case when v_one then customer_id = v_cust else table_no = p_table end)) then
    raise exception 'Nothing to settle';
  end if;
  if v_one then
    select offer_code, use_points into v_code, v_use from public.calls
     where kind in ('bill','upi') and resolved_at is null and phone = v_phone order by id desc limit 1;
  else
    select phone, offer_code, use_points into v_phone, v_code, v_use from public.calls
     where table_no = p_table and kind in ('bill','upi') and resolved_at is null order by id desc limit 1;
    if v_phone is null then
      select c.phone into v_phone from public.orders o join public.customers c on c.id = o.customer_id
       where o.table_no = p_table and not o.paid order by o.id desc limit 1;
    end if;
  end if;
  if p_method = 'due' and v_phone is null then raise exception 'To keep a bill as due, the customer''s mobile number is needed'; end if;
  b := public.calc_bill(p_table, v_phone, v_code, coalesce(v_use, false), v_one);
  v_total := (b->>'total')::int;
  if p_method = 'due' then v_due := v_total; end if;
  select coalesce(jsonb_agg(jsonb_build_object('item_id', i.item_id, 'qty', i.qty, 'price', i.price)), '[]'::jsonb) into v_items
    from public.order_items i join public.orders o on o.id = i.order_id
   where not o.paid and o.status <> 'cancelled' and o.online_id is null
     and (case when v_one then o.customer_id = v_cust else o.table_no = p_table end);
  insert into public.payments(table_no, total, method, phone, items, received_by, subtotal, discount, offer_code, points_used, due_amount)
  values (p_table, v_total, p_method, v_phone, v_items, (select auth.uid()), (b->>'subtotal')::int, (b->>'discount')::int, b->>'offer_code', (b->>'points_used')::int, v_due)
  returning id into v_pay;
  if v_due > 0 then
    insert into public.dues(phone, customer_id, name, payment_id, amount, note, by_user, by_name)
    values (v_phone, (select id from public.customers where phone = v_phone), (select name from public.customers where phone = v_phone), v_pay, v_due, 'Bill ' || p_table, (select auth.uid()), public.actor_name());
  end if;
  if (b->>'offer_id') is not null then
    insert into public.offer_redemptions(offer_id, phone, table_no, discount) values ((b->>'offer_id')::bigint, v_phone, p_table, (b->>'discount')::int);
  end if;
  update public.orders set paid = true, status = case when status = 'ready' then 'served' else status end
   where not paid and online_id is null and (case when v_one then customer_id = v_cust else table_no = p_table end);
  update public.calls set resolved_at = now()
   where kind in ('bill','upi') and resolved_at is null and (case when v_one then phone = v_phone else table_no = p_table end);
  if v_phone is not null then
    insert into public.customers(phone, points, visits, last_visit, total_spent) values (v_phone, ((v_total - v_due) / 50) * 5, 1, now(), v_total)
    on conflict (phone) do update set points = greatest(0, public.customers.points - coalesce((b->>'points_spent')::int, 0)) + ((v_total - v_due) / 50) * 5,
      visits = public.customers.visits + 1, last_visit = now(), total_spent = public.customers.total_spent + v_total;
  end if;
  return v_total;
end $function$;

-- owner/manager: how much of a settled bill is still unpaid (0 = fully paid). The received part keeps its Cash / UPI.
create or replace function public.set_bill_due(p_payment bigint, p_due integer, p_method text default null)
 returns integer language plpgsql security definer set search_path to ''
as $function$
declare p public.payments; v_delta int;
begin
  perform public.require_role(array['owner','manager']);
  select * into p from public.payments where id = p_payment for update;
  if not found then raise exception 'Bill not found'; end if;
  if p.phone is null then raise exception 'To keep a bill as due, the customer''s mobile number is needed'; end if;
  if p_due is null or p_due < 0 or p_due > p.total then raise exception 'Due must be between 0 and %', p.total; end if;
  if p_method is not null and p_method not in ('cash','upi') then raise exception 'Invalid method'; end if;
  v_delta := p_due - p.due_amount;
  if v_delta = 0 then return p_due; end if;
  update public.payments set due_amount = p_due,
         method = case when p_due = p.total then 'due' when p.method = 'due' then coalesce(p_method, 'cash') else coalesce(p_method, p.method) end
   where id = p.id;
  insert into public.dues(phone, customer_id, name, payment_id, amount, note, by_user, by_name)
  values (p.phone, (select id from public.customers where phone = p.phone), (select name from public.customers where phone = p.phone), p.id, v_delta,
          case when v_delta > 0 then 'Due on bill ' || p.table_no else 'Due reduced on bill ' || p.table_no end, (select auth.uid()), public.actor_name());
  return p_due;
end $function$;

-- collect (part of) a customer's due in cash or UPI
create or replace function public.collect_due(p_phone text, p_amount integer, p_method text)
 returns integer language plpgsql security definer set search_path to ''
as $function$
declare v_phone text := regexp_replace(coalesce(p_phone, ''), '\D', '', 'g'); v_bal int;
begin
  perform public.require_role(array['owner','manager']);
  if p_method not in ('cash','upi') then raise exception 'Invalid method'; end if;
  perform 1 from public.customers where phone = v_phone for update;
  select coalesce(sum(amount), 0) into v_bal from public.dues where phone = v_phone;
  if v_bal <= 0 then raise exception 'No due for this customer'; end if;
  if p_amount is null or p_amount < 1 or p_amount > v_bal then raise exception 'Amount must be between 1 and %', v_bal; end if;
  insert into public.dues(phone, customer_id, name, amount, method, note, by_user, by_name)
  values (v_phone, (select id from public.customers where phone = v_phone), (select name from public.customers where phone = v_phone), -p_amount, p_method, 'Due collected', (select auth.uid()), public.actor_name());
  return v_bal - p_amount;
end $function$;

-- customers who still owe money
create or replace function public.due_list()
 returns table(phone text, name text, balance integer, since timestamptz, last_at timestamptz)
 language plpgsql stable security definer set search_path to ''
as $function$
begin
  perform public.require_role(array['owner','manager']);
  return query select d.phone, max(coalesce(c.name, d.name)), sum(d.amount)::int, min(d.created_at) filter (where d.amount > 0), max(d.created_at)
    from public.dues d left join public.customers c on c.phone = d.phone group by d.phone having sum(d.amount) > 0 order by 4;
end $function$;

revoke all on function public.set_bill_due(bigint, integer, text) from public;
revoke all on function public.collect_due(text, integer, text) from public;
revoke all on function public.due_list() from public;
grant execute on function public.set_bill_due(bigint, integer, text), public.collect_due(text, integer, text), public.due_list() to authenticated;

-- reports: Cash / UPI = money actually received (bill minus its due, plus dues collected that day)
do $$ declare d text := pg_get_functiondef('public.owner_report(date,date)'::regprocedure); r text[][] := array[
  array['sum(total) filter (where method = ''upi'') upi, sum(total) filter (where method <> ''upi'') cash',
        'sum(total - due_amount) filter (where method = ''upi'') upi, sum(total - due_amount) filter (where method not in (''upi'',''due'')) cash, sum(due_amount) due_new'],
  array['  pur as (select bill_date d',
        '  col as (select (created_at at time zone ''Asia/Kolkata'')::date d, sum(-amount) filter (where method = ''upi'') cupi, sum(-amount) filter (where method = ''cash'') ccash
          from public.dues where amount < 0 and (created_at at time zone ''Asia/Kolkata'')::date between v_from and v_to group by 1),
  pur as (select bill_date d'],
  array['coalesce(pay.upi, 0) upi, coalesce(pay.cash, 0) cash,',
        'coalesce(pay.upi, 0) + coalesce(col.cupi, 0) upi, coalesce(pay.cash, 0) + coalesce(col.ccash, 0) cash, coalesce(pay.due_new, 0) due_new, coalesce(col.cupi, 0) + coalesce(col.ccash, 0) due_in,'],
  array['from d left join pay using (d) left join pur using (d)', 'from d left join pay using (d) left join col using (d) left join pur using (d)'],
  array['''upi'', sum(upi), ''cash'', sum(cash),', '''upi'', sum(upi), ''cash'', sum(cash), ''due_new'', sum(due_new), ''due_in'', sum(due_in),'],
  array['''cash_sales'', coalesce((select sum(total) from public.payments where method <> ''upi'' and (created_at at time zone ''Asia/Kolkata'')::date between v_from and v_to), 0),',
        '''cash_sales'', coalesce((select sum(total - due_amount) from public.payments where method not in (''upi'',''due'') and (created_at at time zone ''Asia/Kolkata'')::date between v_from and v_to), 0)
                      + coalesce((select sum(-amount) from public.dues where amount < 0 and method = ''cash'' and (created_at at time zone ''Asia/Kolkata'')::date between v_from and v_to), 0),'],
  array['''stock_value'',', '''due_pending'', coalesce((select sum(amount) from public.dues), 0),
    ''stock_value'',']];
  i int;
begin
  for i in 1..array_length(r, 1) loop
    if (length(d) - length(replace(d, r[i][1], ''))) / length(r[i][1]) <> 1 then raise exception 'owner_report: expected one "%"', r[i][1]; end if;
    d := replace(d, r[i][1], r[i][2]);
  end loop;
  execute d;
end $$;

-- 041b: allow method 'due'; a bill's due can never be more than the bill
alter table public.payments drop constraint if exists payments_method_check;
alter table public.payments add constraint payments_method_check check (method = any (array['upi','cash','due']));
alter table public.payments add constraint payments_due_check check (due_amount >= 0 and due_amount <= total);

-- 041c: reward points stay on the full bill (as before), also when part of it is kept as due
do $$ declare d text := pg_get_functiondef('public.settle_table(text,text,text,uuid)'::regprocedure); s text := '((v_total - v_due) / 50) * 5'; begin
  if (length(d) - length(replace(d, s, ''))) / length(s) <> 2 then raise exception 'settle_table: expected two'; end if;
  execute replace(d, s, '(v_total / 50) * 5');
end $$;
