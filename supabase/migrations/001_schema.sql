-- Annapurna restaurant app: schema, security and server functions
create table public.categories(
  id text primary key, name_en text not null, name_hi text not null,
  station text not null check (station in ('hot','sp','bev')), sort int not null default 0);

create table public.menu_items(
  id text primary key, category_id text not null references public.categories(id),
  name_en text not null, name_hi text not null, price int not null check (price > 0),
  jain smallint not null default 0 check (jain in (0,1,2)),
  station text not null check (station in ('hot','sp','bev')),
  pair_item_id text references public.menu_items(id), pair_price int check (pair_price > 0),
  available boolean not null default true, sort int not null default 0);
create index menu_items_category_idx on public.menu_items(category_id);
create index menu_items_pair_idx on public.menu_items(pair_item_id);

create table public.restaurant_tables(table_no text primary key, sort int not null default 0);

create table public.staff(
  user_id uuid primary key references auth.users(id) on delete cascade,
  name text not null default '', role text not null check (role in ('owner','manager','kitchen','waiter')),
  created_at timestamptz not null default now());

create table public.orders(
  id bigint generated always as identity primary key,
  table_no text not null references public.restaurant_tables(table_no),
  round int not null, status text not null default 'new' check (status in ('new','cooking','ready','served','cancelled')),
  paid boolean not null default false, subtotal int not null default 0,
  created_at timestamptz not null default now());
create index orders_open_idx on public.orders(table_no) where not paid;

create table public.order_items(
  id bigint generated always as identity primary key,
  order_id bigint not null references public.orders(id) on delete cascade,
  item_id text not null references public.menu_items(id),
  name_en text not null, name_hi text not null,
  qty int not null check (qty between 1 and 20), price int not null,
  jain boolean not null default false, is_deal boolean not null default false,
  station text not null, done boolean not null default false);
create index order_items_order_idx on public.order_items(order_id);
create index order_items_item_idx on public.order_items(item_id);

create table public.calls(
  id bigint generated always as identity primary key,
  table_no text not null references public.restaurant_tables(table_no),
  kind text not null check (kind in ('waiter','paani','bill','upi')),
  amount int, phone text, created_at timestamptz not null default now(), resolved_at timestamptz);
create index calls_open_idx on public.calls(table_no) where resolved_at is null;

create table public.payments(
  id bigint generated always as identity primary key,
  table_no text not null, total int not null, method text not null check (method in ('upi','cash')),
  phone text, items jsonb not null default '[]'::jsonb,
  received_by uuid references auth.users(id), created_at timestamptz not null default now());
create index payments_created_idx on public.payments(created_at);
create index payments_received_idx on public.payments(received_by);

create table public.customers(
  phone text primary key check (phone ~ '^[6-9][0-9]{9}$'),
  points int not null default 0, visits int not null default 0,
  created_at timestamptz not null default now(), last_visit timestamptz);

create table public.stock_items(
  id bigint generated always as identity primary key,
  name_en text not null, name_hi text not null, unit text not null,
  qty numeric not null default 0, low_at numeric not null default 0, updated_at timestamptz not null default now());

create table public.feedback(
  id bigint generated always as identity primary key, table_no text,
  message text not null check (char_length(message) between 1 and 1000),
  created_at timestamptz not null default now());

-- helpers
create function public.my_role() returns text language sql stable security definer set search_path = '' as
$$ select role from public.staff where user_id = (select auth.uid()) $$;
create function public.is_staff() returns boolean language sql stable security definer set search_path = '' as
$$ select exists(select 1 from public.staff where user_id = (select auth.uid())) $$;

-- row level security
alter table public.categories enable row level security;
alter table public.menu_items enable row level security;
alter table public.restaurant_tables enable row level security;
alter table public.staff enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;
alter table public.calls enable row level security;
alter table public.payments enable row level security;
alter table public.customers enable row level security;
alter table public.stock_items enable row level security;
alter table public.feedback enable row level security;

create policy "menu categories are public" on public.categories for select to anon, authenticated using (true);
create policy "menu items are public" on public.menu_items for select to anon, authenticated using (true);
create policy "owner edits menu" on public.menu_items for update to authenticated
  using ((select public.my_role()) in ('owner','manager')) with check ((select public.my_role()) in ('owner','manager'));
create policy "tables are public" on public.restaurant_tables for select to anon, authenticated using (true);
create policy "staff see staff" on public.staff for select to authenticated using ((select public.is_staff()));
create policy "staff see orders" on public.orders for select to authenticated using ((select public.is_staff()));
create policy "staff see order items" on public.order_items for select to authenticated using ((select public.is_staff()));
create policy "staff see calls" on public.calls for select to authenticated using ((select public.is_staff()));
create policy "staff see payments" on public.payments for select to authenticated using ((select public.is_staff()));
create policy "staff see customers" on public.customers for select to authenticated using ((select public.is_staff()));
create policy "staff see feedback" on public.feedback for select to authenticated using ((select public.is_staff()));
create policy "staff see stock" on public.stock_items for select to authenticated using ((select public.is_staff()));
create policy "owner adds stock" on public.stock_items for insert to authenticated
  with check ((select public.my_role()) in ('owner','manager'));
create policy "owner updates stock" on public.stock_items for update to authenticated
  using ((select public.my_role()) in ('owner','manager')) with check ((select public.my_role()) in ('owner','manager'));
create policy "owner deletes stock" on public.stock_items for delete to authenticated
  using ((select public.my_role()) in ('owner','manager'));

-- guest functions (no login; prices are always taken from the database)
create function public.place_order(p_table text, p_items jsonb) returns bigint
language plpgsql security definer set search_path = '' as $$
declare v_order bigint; v_round int; v_sub int := 0; r record; m public.menu_items; v_price int; v_deal boolean;
begin
  if not exists(select 1 from public.restaurant_tables where table_no = p_table) then raise exception 'Invalid table'; end if;
  if jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) not between 1 and 30 then raise exception 'Invalid items'; end if;
  select count(*) + 1 into v_round from public.orders where table_no = p_table and not paid and status <> 'cancelled';
  if v_round > 15 then raise exception 'Too many open orders on this table'; end if;
  insert into public.orders(table_no, round) values (p_table, v_round) returning id into v_order;
  for r in select * from jsonb_to_recordset(p_items) as x(item_id text, qty int, jain boolean, deal_from text) loop
    select * into m from public.menu_items where id = r.item_id and available;
    if not found then raise exception 'Item not available: %', r.item_id; end if;
    if r.qty is null or r.qty < 1 or r.qty > 20 then raise exception 'Invalid quantity'; end if;
    v_price := m.price; v_deal := false;
    if r.deal_from is not null
       and exists(select 1 from public.menu_items s where s.id = r.deal_from and s.pair_item_id = m.id)
       and exists(select 1 from jsonb_to_recordset(p_items) as y(item_id text, deal_from text) where y.item_id = r.deal_from and y.deal_from is null) then
      select s.pair_price into v_price from public.menu_items s where s.id = r.deal_from;
      v_deal := true;
    end if;
    insert into public.order_items(order_id, item_id, name_en, name_hi, qty, price, jain, is_deal, station)
    values (v_order, m.id, m.name_en, m.name_hi, r.qty, v_price, coalesce(r.jain, false) and m.jain = 1, v_deal, m.station);
    v_sub := v_sub + v_price * r.qty;
  end loop;
  update public.orders set subtotal = v_sub where id = v_order;
  return v_order;
end $$;

create function public.guest_table_status(p_table text) returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object(
    'orders', coalesce((select jsonb_agg(jsonb_build_object('id', o.id, 'round', o.round, 'status', o.status, 'subtotal', o.subtotal,
        'items', (select jsonb_agg(jsonb_build_object('item_id', i.item_id, 'qty', i.qty, 'price', i.price, 'jain', i.jain, 'is_deal', i.is_deal) order by i.id)
                  from public.order_items i where i.order_id = o.id)) order by o.id)
      from public.orders o where o.table_no = p_table and not o.paid and o.status <> 'cancelled'), '[]'::jsonb),
    'pay_pending', exists(select 1 from public.calls c where c.table_no = p_table and c.kind in ('bill','upi') and c.resolved_at is null))
$$;

create function public.guest_call(p_table text, p_kind text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if p_kind not in ('waiter','paani') then raise exception 'Invalid call'; end if;
  if not exists(select 1 from public.restaurant_tables where table_no = p_table) then raise exception 'Invalid table'; end if;
  if not exists(select 1 from public.calls where table_no = p_table and kind = p_kind and resolved_at is null) then
    insert into public.calls(table_no, kind) values (p_table, p_kind);
  end if;
end $$;

create function public.request_payment(p_table text, p_method text, p_phone text) returns int
language plpgsql security definer set search_path = '' as $$
declare v_total int; v_kind text := case when p_method = 'upi' then 'upi' else 'bill' end; v_phone text := nullif(p_phone, '');
begin
  if p_method not in ('upi','cash') then raise exception 'Invalid method'; end if;
  if v_phone is not null and v_phone !~ '^[6-9][0-9]{9}$' then raise exception 'Invalid phone'; end if;
  select round(coalesce(sum(subtotal), 0) * 1.05) into v_total from public.orders where table_no = p_table and not paid and status <> 'cancelled';
  if v_total = 0 then raise exception 'Nothing to pay'; end if;
  update public.calls set kind = v_kind, amount = v_total, phone = v_phone
   where table_no = p_table and kind in ('bill','upi') and resolved_at is null;
  if not found then insert into public.calls(table_no, kind, amount, phone) values (p_table, v_kind, v_total, v_phone); end if;
  return v_total;
end $$;

create function public.submit_feedback(p_table text, p_message text) returns void
language sql security definer set search_path = '' as $$
  insert into public.feedback(table_no, message) values (p_table, left(trim(p_message), 1000))
$$;

-- staff functions (login required; role checked inside)
create function public.require_role(p_roles text[]) returns void
language plpgsql stable security definer set search_path = '' as $$
begin
  if coalesce(public.my_role(), '') <> all(p_roles) then raise exception 'Not allowed'; end if;
end $$;

create function public.kitchen_start(p_order bigint) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.require_role(array['owner','manager','kitchen']);
  update public.orders set status = 'cooking' where id = p_order and status = 'new';
end $$;

create function public.kitchen_ready(p_order bigint, p_station text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.require_role(array['owner','manager','kitchen']);
  update public.order_items set done = true where order_id = p_order and station = p_station;
  update public.orders o set status = case when not exists(select 1 from public.order_items i where i.order_id = o.id and not i.done) then 'ready' else 'cooking' end
   where o.id = p_order and o.status in ('new','cooking');
end $$;

create function public.serve_order(p_order bigint) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.require_role(array['owner','manager','waiter']);
  update public.orders set status = 'served' where id = p_order and status = 'ready';
end $$;

create function public.cancel_order(p_order bigint) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.require_role(array['owner','manager']);
  update public.orders set status = 'cancelled' where id = p_order and not paid;
end $$;

create function public.resolve_call(p_call bigint) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.require_role(array['owner','manager','waiter','kitchen']);
  update public.calls set resolved_at = now() where id = p_call and kind in ('waiter','paani');
end $$;

create function public.settle_table(p_table text, p_method text) returns int
language plpgsql security definer set search_path = '' as $$
declare v_total int; v_items jsonb; v_phone text;
begin
  perform public.require_role(array['owner','manager','waiter']);
  if p_method not in ('upi','cash') then raise exception 'Invalid method'; end if;
  select round(coalesce(sum(subtotal), 0) * 1.05) into v_total from public.orders where table_no = p_table and not paid and status <> 'cancelled';
  if v_total = 0 then raise exception 'Nothing to settle'; end if;
  select coalesce(jsonb_agg(jsonb_build_object('item_id', i.item_id, 'qty', i.qty, 'price', i.price)), '[]'::jsonb) into v_items
    from public.order_items i join public.orders o on o.id = i.order_id
   where o.table_no = p_table and not o.paid and o.status <> 'cancelled';
  select phone into v_phone from public.calls where table_no = p_table and kind in ('bill','upi') and resolved_at is null order by id desc limit 1;
  insert into public.payments(table_no, total, method, phone, items, received_by) values (p_table, v_total, p_method, v_phone, v_items, (select auth.uid()));
  update public.orders set paid = true, status = case when status = 'cancelled' then status else 'served' end where table_no = p_table and not paid;
  update public.calls set resolved_at = now() where table_no = p_table and kind in ('bill','upi') and resolved_at is null;
  if v_phone is not null then
    insert into public.customers(phone, points, visits, last_visit) values (v_phone, (v_total / 100) * 5, 1, now())
    on conflict (phone) do update set points = public.customers.points + (v_total / 100) * 5, visits = public.customers.visits + 1, last_visit = now();
  end if;
  return v_total;
end $$;

create function public.claim_owner(p_name text) returns boolean
language plpgsql security definer set search_path = '' as $$
begin
  if (select auth.uid()) is null then raise exception 'Login first'; end if;
  if exists(select 1 from public.staff) then return false; end if;
  insert into public.staff(user_id, name, role) values ((select auth.uid()), coalesce(nullif(trim(p_name), ''), 'Owner'), 'owner');
  return true;
end $$;

create function public.add_staff(p_email text, p_name text, p_role text) returns text
language plpgsql security definer set search_path = '' as $$
declare v_uid uuid;
begin
  perform public.require_role(array['owner']);
  if p_role not in ('manager','kitchen','waiter') then raise exception 'Invalid role'; end if;
  select id into v_uid from auth.users where lower(email) = lower(trim(p_email));
  if v_uid is null then return 'not_found'; end if;
  insert into public.staff(user_id, name, role) values (v_uid, coalesce(nullif(trim(p_name), ''), split_part(p_email, '@', 1)), p_role)
  on conflict (user_id) do update set name = excluded.name, role = excluded.role;
  return 'ok';
end $$;

create function public.remove_staff(p_user uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.require_role(array['owner']);
  delete from public.staff where user_id = p_user and role <> 'owner';
end $$;

-- live updates for kitchen, floor and owner screens
alter publication supabase_realtime add table public.orders, public.order_items, public.calls, public.payments;
