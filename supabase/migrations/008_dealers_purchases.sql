-- 008: dealer (supplier) ledger, purchase bills, payments to dealers, stock movement log.
-- Owner + manager enter everything; only the owner can cancel (void) an entry. Nothing is ever hard-deleted.

alter table public.stock_items add column if not exists last_price numeric(12,2) not null default 0;

create table if not exists public.suppliers (
  id bigint generated always as identity primary key,
  name text not null check (char_length(trim(name)) between 2 and 80),
  phone text check (phone is null or phone ~ '^[0-9+ ]{6,15}$'),
  note text check (note is null or char_length(note) <= 300),
  active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.purchases (
  id bigint generated always as identity primary key,
  supplier_id bigint not null references public.suppliers(id),
  bill_no text check (bill_no is null or char_length(bill_no) <= 40),
  bill_date date not null default (now() at time zone 'Asia/Kolkata')::date,
  total numeric(12,2) not null default 0,
  note text check (note is null or char_length(note) <= 300),
  voided boolean not null default false,
  created_by text,
  created_at timestamptz not null default now()
);
create index if not exists purchases_supplier_idx on public.purchases(supplier_id);

create table if not exists public.purchase_items (
  id bigint generated always as identity primary key,
  purchase_id bigint not null references public.purchases(id),
  stock_item_id bigint not null references public.stock_items(id),
  qty numeric(12,3) not null check (qty > 0),
  rate numeric(12,2) not null check (rate >= 0),
  amount numeric(12,2) not null
);
create index if not exists purchase_items_purchase_idx on public.purchase_items(purchase_id);

create table if not exists public.supplier_payments (
  id bigint generated always as identity primary key,
  supplier_id bigint not null references public.suppliers(id),
  amount numeric(12,2) not null check (amount > 0),
  method text not null check (method in ('cash','upi','bank','cheque')),
  paid_on date not null default (now() at time zone 'Asia/Kolkata')::date,
  note text check (note is null or char_length(note) <= 300),
  purchase_id bigint references public.purchases(id),
  voided boolean not null default false,
  created_by text,
  created_at timestamptz not null default now()
);
create index if not exists supplier_payments_supplier_idx on public.supplier_payments(supplier_id);

create table if not exists public.stock_moves (
  id bigint generated always as identity primary key,
  stock_item_id bigint not null references public.stock_items(id),
  kind text not null check (kind in ('purchase','used','wastage','count','void')),
  change numeric(12,3) not null,
  qty_after numeric(12,3) not null,
  value numeric(12,2) not null default 0,
  purchase_id bigint references public.purchases(id),
  note text check (note is null or char_length(note) <= 300),
  created_by text,
  created_at timestamptz not null default now()
);
create index if not exists stock_moves_item_idx on public.stock_moves(stock_item_id, created_at desc);

alter table public.suppliers enable row level security;
alter table public.purchases enable row level security;
alter table public.purchase_items enable row level security;
alter table public.supplier_payments enable row level security;
alter table public.stock_moves enable row level security;

create policy "managers see suppliers" on public.suppliers for select to authenticated using ((select public.my_role()) in ('owner','manager'));
create policy "managers add suppliers" on public.suppliers for insert to authenticated with check ((select public.my_role()) in ('owner','manager'));
create policy "managers edit suppliers" on public.suppliers for update to authenticated using ((select public.my_role()) in ('owner','manager')) with check ((select public.my_role()) in ('owner','manager'));
create policy "managers see purchases" on public.purchases for select to authenticated using ((select public.my_role()) in ('owner','manager'));
create policy "managers see purchase items" on public.purchase_items for select to authenticated using ((select public.my_role()) in ('owner','manager'));
create policy "managers see dealer payments" on public.supplier_payments for select to authenticated using ((select public.my_role()) in ('owner','manager'));
create policy "managers see stock moves" on public.stock_moves for select to authenticated using ((select public.my_role()) in ('owner','manager'));

-- who did it (staff name, else email) for the audit trail
create or replace function public.actor_name() returns text
language sql stable security definer set search_path = '' as $$
  select coalesce((select s.name from public.staff s where s.user_id = auth.uid()), (select u.email from auth.users u where u.id = auth.uid()), 'staff')
$$;
revoke all on function public.actor_name() from public, anon, authenticated;

-- New purchase bill: items raise stock, optional payment on the spot. Returns the purchase id.
-- p_items: [{"stock_item_id":1,"qty":5,"rate":42.5}, ...]
create or replace function public.record_purchase(p_supplier bigint, p_bill_no text, p_date date, p_items jsonb, p_paid numeric default 0, p_method text default 'cash', p_note text default null)
returns bigint language plpgsql security definer set search_path = '' as $$
declare v_id bigint; v_total numeric(12,2) := 0; r record; v_amt numeric(12,2); v_after numeric(12,3); v_who text := public.actor_name();
begin
  perform public.require_role(array['owner','manager']);
  if not exists(select 1 from public.suppliers where id = p_supplier) then raise exception 'Choose a dealer'; end if;
  if jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) not between 1 and 60 then raise exception 'Add at least one item'; end if;
  if p_date is not null and (p_date > (now() at time zone 'Asia/Kolkata')::date + 1 or p_date < (now() at time zone 'Asia/Kolkata')::date - 400) then raise exception 'Check the bill date'; end if;
  if coalesce(p_paid, 0) < 0 then raise exception 'Paid amount cannot be negative'; end if;
  insert into public.purchases(supplier_id, bill_no, bill_date, note, created_by)
  values (p_supplier, nullif(trim(coalesce(p_bill_no, '')), ''), coalesce(p_date, (now() at time zone 'Asia/Kolkata')::date), nullif(trim(coalesce(p_note, '')), ''), v_who)
  returning id into v_id;
  for r in select (e->>'stock_item_id')::bigint as sid, (e->>'qty')::numeric as qty, (e->>'rate')::numeric as rate from jsonb_array_elements(p_items) e loop
    if r.qty is null or r.qty <= 0 or r.qty > 100000 then raise exception 'Quantity must be more than 0'; end if;
    if r.rate is null or r.rate < 0 or r.rate > 1000000 then raise exception 'Check the rate'; end if;
    if not exists(select 1 from public.stock_items where id = r.sid) then raise exception 'Unknown stock item'; end if;
    v_amt := round(r.qty * r.rate, 2);
    v_total := v_total + v_amt;
    insert into public.purchase_items(purchase_id, stock_item_id, qty, rate, amount) values (v_id, r.sid, r.qty, r.rate, v_amt);
    update public.stock_items set qty = qty + r.qty, last_price = r.rate, updated_at = now() where id = r.sid returning qty into v_after;
    insert into public.stock_moves(stock_item_id, kind, change, qty_after, value, purchase_id, created_by) values (r.sid, 'purchase', r.qty, v_after, v_amt, v_id, v_who);
  end loop;
  update public.purchases set total = v_total where id = v_id;
  if coalesce(p_paid, 0) > 0 then
    if p_paid > v_total then raise exception 'Paid amount is more than the bill'; end if;
    if p_method not in ('cash','upi','bank','cheque') then raise exception 'Choose how you paid'; end if;
    insert into public.supplier_payments(supplier_id, amount, method, paid_on, note, purchase_id, created_by)
    values (p_supplier, p_paid, p_method, coalesce(p_date, (now() at time zone 'Asia/Kolkata')::date), 'Paid with bill', v_id, v_who);
  end if;
  return v_id;
end $$;

-- Payment to a dealer (part or full, against the running balance)
create or replace function public.record_supplier_payment(p_supplier bigint, p_amount numeric, p_method text, p_date date default null, p_note text default null)
returns bigint language plpgsql security definer set search_path = '' as $$
declare v_id bigint;
begin
  perform public.require_role(array['owner','manager']);
  if not exists(select 1 from public.suppliers where id = p_supplier) then raise exception 'Choose a dealer'; end if;
  if coalesce(p_amount, 0) <= 0 or p_amount > 10000000 then raise exception 'Enter the amount paid'; end if;
  if p_method not in ('cash','upi','bank','cheque') then raise exception 'Choose how you paid'; end if;
  insert into public.supplier_payments(supplier_id, amount, method, paid_on, note, created_by)
  values (p_supplier, round(p_amount, 2), p_method, coalesce(p_date, (now() at time zone 'Asia/Kolkata')::date), nullif(trim(coalesce(p_note, '')), ''), public.actor_name())
  returning id into v_id;
  return v_id;
end $$;

-- Stock change: used (taken to kitchen), wastage (spoiled), count (closing count sets the real quantity)
create or replace function public.record_stock_change(p_item bigint, p_kind text, p_qty numeric, p_note text default null)
returns numeric language plpgsql security definer set search_path = '' as $$
declare v_now numeric(12,3); v_change numeric(12,3); v_after numeric(12,3); v_price numeric(12,2);
begin
  perform public.require_role(array['owner','manager']);
  if p_kind not in ('used','wastage','count') then raise exception 'Invalid stock change'; end if;
  if p_qty is null or p_qty < 0 or p_qty > 100000 then raise exception 'Check the quantity'; end if;
  select qty, last_price into v_now, v_price from public.stock_items where id = p_item for update;
  if not found then raise exception 'Unknown stock item'; end if;
  v_change := case when p_kind = 'count' then p_qty - v_now else -p_qty end;
  if p_kind <> 'count' and p_qty = 0 then raise exception 'Quantity must be more than 0'; end if;
  v_after := greatest(v_now + v_change, 0);
  v_change := v_after - v_now;
  update public.stock_items set qty = v_after, updated_at = now() where id = p_item;
  insert into public.stock_moves(stock_item_id, kind, change, qty_after, value, note, created_by)
  values (p_item, p_kind, v_change, v_after, round(abs(v_change) * v_price, 2), nullif(trim(coalesce(p_note, '')), ''), public.actor_name());
  return v_after;
end $$;

-- Owner only: cancel a wrong bill (stock goes back down) or a wrong payment. Kept in history as cancelled.
create or replace function public.void_purchase(p_id bigint) returns void
language plpgsql security definer set search_path = '' as $$
declare r record; v_after numeric(12,3); v_who text := public.actor_name();
begin
  perform public.require_role(array['owner']);
  if not exists(select 1 from public.purchases where id = p_id and not voided) then raise exception 'Bill not found or already cancelled'; end if;
  update public.purchases set voided = true where id = p_id;
  update public.supplier_payments set voided = true where purchase_id = p_id;
  for r in select stock_item_id, qty, amount from public.purchase_items where purchase_id = p_id loop
    update public.stock_items set qty = greatest(qty - r.qty, 0), updated_at = now() where id = r.stock_item_id returning qty into v_after;
    insert into public.stock_moves(stock_item_id, kind, change, qty_after, value, purchase_id, note, created_by)
    values (r.stock_item_id, 'void', -r.qty, v_after, r.amount, p_id, 'Bill cancelled', v_who);
  end loop;
end $$;

create or replace function public.void_supplier_payment(p_id bigint) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.require_role(array['owner']);
  update public.supplier_payments set voided = true where id = p_id and not voided;
  if not found then raise exception 'Payment not found or already cancelled'; end if;
end $$;

revoke all on function public.record_purchase(bigint,text,date,jsonb,numeric,text,text), public.record_supplier_payment(bigint,numeric,text,date,text),
  public.record_stock_change(bigint,text,numeric,text), public.void_purchase(bigint), public.void_supplier_payment(bigint) from public, anon;
grant execute on function public.record_purchase(bigint,text,date,jsonb,numeric,text,text), public.record_supplier_payment(bigint,numeric,text,date,text),
  public.record_stock_change(bigint,text,numeric,text), public.void_purchase(bigint), public.void_supplier_payment(bigint) to authenticated;
