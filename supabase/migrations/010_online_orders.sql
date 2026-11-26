-- 010: own online ordering (delivery within a radius of Metro Tower + takeaway).
-- Online orders flow into the same kitchen tickets, payments and profit & loss as dine-in.

-- ---------- settings ----------
alter table public.settings
  add column if not exists shop_lat numeric(9,6) not null default 22.753495,
  add column if not exists shop_lng numeric(9,6) not null default 75.897054,
  add column if not exists delivery_on boolean not null default true,
  add column if not exists takeaway_on boolean not null default true,
  add column if not exists online_paused boolean not null default false,
  add column if not exists delivery_radius_km numeric(4,1) not null default 3 check (delivery_radius_km between 0.5 and 15),
  add column if not exists delivery_fee int not null default 30 check (delivery_fee between 0 and 500),
  add column if not exists free_delivery_above int not null default 499 check (free_delivery_above >= 0),
  add column if not exists min_order int not null default 199 check (min_order >= 0),
  add column if not exists cod_on boolean not null default true,
  add column if not exists prep_minutes int not null default 25 check (prep_minutes between 5 and 120);

-- ---------- tables ----------
create table if not exists public.online_orders (
  id bigint generated always as identity primary key,
  token text not null unique default replace(gen_random_uuid()::text, '-', ''),
  kind text not null check (kind in ('delivery','takeaway')),
  customer_id uuid references public.customers(id),
  name text not null,
  phone text not null,
  address text check (address is null or char_length(address) <= 300),
  landmark text check (landmark is null or char_length(landmark) <= 150),
  lat numeric(9,6), lng numeric(9,6), distance_km numeric(5,2),
  items_total int not null default 0,
  delivery_fee int not null default 0,
  total int not null default 0,
  pay_method text not null check (pay_method in ('upi','cod')),
  pay_status text not null default 'pending' check (pay_status in ('pending','claimed','paid')),
  status text not null default 'new' check (status in ('new','accepted','out','done','rejected')),
  eta_minutes int,
  rider text check (rider is null or char_length(rider) <= 60),
  reject_reason text check (reject_reason is null or char_length(reject_reason) <= 200),
  note text check (note is null or char_length(note) <= 300),
  source text, campaign text,
  created_at timestamptz not null default now(),
  accepted_at timestamptz, out_at timestamptz, done_at timestamptz
);
create index if not exists online_orders_status_idx on public.online_orders(status, created_at desc);
create index if not exists online_orders_phone_idx on public.online_orders(phone, created_at desc);

create table if not exists public.online_order_items (
  id bigint generated always as identity primary key,
  online_id bigint not null references public.online_orders(id),
  item_id text not null references public.menu_items(id),
  name_en text not null, name_hi text not null,
  qty int not null check (qty between 1 and 20),
  price int not null,
  jain boolean not null default false,
  station text not null
);
create index if not exists online_order_items_idx on public.online_order_items(online_id);

alter table public.online_orders enable row level security;
alter table public.online_order_items enable row level security;
create policy "staff see online orders" on public.online_orders for select to authenticated using ((select public.is_staff()));
create policy "staff see online items" on public.online_order_items for select to authenticated using ((select public.is_staff()));

-- kitchen tickets for online orders hang off a hidden "ONLINE" table
insert into public.restaurant_tables(table_no, sort) values ('ONLINE', 9999) on conflict (table_no) do nothing;
alter table public.orders add column if not exists online_id bigint references public.online_orders(id);
alter table public.payments add column if not exists channel text not null default 'dine_in' check (channel in ('dine_in','delivery','takeaway'));

-- hide the ONLINE pseudo-table from the QR list
create or replace function public.table_qr_list() returns table(table_no text, qr_token text, sort int)
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.require_role(array['owner','manager']);
  return query select t.table_no, t.qr_token, t.sort from public.restaurant_tables t where t.table_no <> 'ONLINE' order by t.sort;
end $$;

-- distance in km between two points (haversine)
create or replace function public.km_between(lat1 numeric, lng1 numeric, lat2 numeric, lng2 numeric) returns numeric
language sql immutable set search_path = '' as $$
  select round((6371 * 2 * asin(sqrt(power(sin(radians((lat2 - lat1) / 2)), 2)
         + cos(radians(lat1)) * cos(radians(lat2)) * power(sin(radians((lng2 - lng1) / 2)), 2))))::numeric, 2)
$$;

-- ---------- customer: place an online order ----------
-- p_items: same shape as place_order: [{"item_id":"maggi0","qty":2,"jain":false}]
create or replace function public.place_online_order(p_kind text, p_items jsonb, p_name text, p_phone text,
  p_lat numeric default null, p_lng numeric default null, p_address text default null, p_landmark text default null,
  p_pay text default 'cod', p_note text default null, p_bday_day int default null, p_bday_month int default null,
  p_source text default null, p_campaign text default null)
returns text language plpgsql security definer set search_path = '' as $$
declare s public.settings; v_id bigint; v_token text; v_cust uuid; v_phone text := regexp_replace(coalesce(p_phone, ''), '\D', '', 'g');
  v_now time := (now() at time zone 'Asia/Kolkata')::time; r record; m public.menu_items; v_sum int := 0; v_fee int := 0; v_km numeric;
begin
  select * into s from public.settings where id = 1;
  if p_kind not in ('delivery','takeaway') then raise exception 'Choose delivery or takeaway'; end if;
  if s.online_paused then raise exception 'We are not taking online orders right now. Please try again in a little while.'; end if;
  if p_kind = 'delivery' and not s.delivery_on then raise exception 'Delivery is not available right now'; end if;
  if p_kind = 'takeaway' and not s.takeaway_on then raise exception 'Takeaway is not available right now'; end if;
  if v_now < s.open_time or v_now > s.close_time - interval '15 minutes' then
    raise exception 'Online orders are open % to %', to_char(s.open_time, 'HH12:MI AM'), to_char(s.close_time - interval '15 minutes', 'HH12:MI AM'); end if;
  if jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) not between 1 and 30 then raise exception 'Your cart is empty'; end if;
  if p_pay not in ('upi','cod') then raise exception 'Choose how you will pay'; end if;
  if p_pay = 'cod' and p_kind = 'delivery' and not s.cod_on then raise exception 'Please pay by UPI for delivery'; end if;
  if (select count(*) from public.online_orders where phone = v_phone and status in ('new','accepted','out')) >= 2 then
    raise exception 'You already have orders on the way. Please wait for them first.'; end if;
  if (select count(*) from public.online_orders where phone = v_phone and created_at > now() - interval '1 day') >= 6 then
    raise exception 'Too many orders today from this number. Please call us.'; end if;

  if p_kind = 'delivery' then
    if p_lat is null or p_lng is null then raise exception 'Please share your location so we can check delivery'; end if;
    v_km := public.km_between(s.shop_lat, s.shop_lng, p_lat, p_lng);
    if v_km > s.delivery_radius_km then
      raise exception 'Sorry, you are % km away. We deliver within % km of Metro Tower, Vijay Nagar. You can choose takeaway instead.', v_km, s.delivery_radius_km; end if;
    if char_length(trim(coalesce(p_address, ''))) < 5 then raise exception 'Please enter your full address'; end if;
  end if;

  v_cust := public.upsert_customer(p_name, p_phone, true, p_bday_day, p_bday_month, p_source, p_campaign);
  insert into public.online_orders(kind, customer_id, name, phone, address, landmark, lat, lng, distance_km, pay_method, note, source, campaign)
  values (p_kind, v_cust, trim(p_name), v_phone, nullif(trim(coalesce(p_address, '')), ''), nullif(trim(coalesce(p_landmark, '')), ''),
          case when p_kind = 'delivery' then p_lat end, case when p_kind = 'delivery' then p_lng end, v_km, p_pay,
          nullif(trim(coalesce(p_note, '')), ''), left(nullif(p_source, ''), 60), left(nullif(p_campaign, ''), 100))
  returning id, token into v_id, v_token;

  for r in select * from jsonb_to_recordset(p_items) as x(item_id text, qty int, jain boolean) loop
    select * into m from public.menu_items where id = r.item_id and available;
    if not found then raise exception 'Sorry, an item just sold out. Please refresh the menu.'; end if;
    if r.qty is null or r.qty < 1 or r.qty > 20 then raise exception 'Invalid quantity'; end if;
    insert into public.online_order_items(online_id, item_id, name_en, name_hi, qty, price, jain, station)
    values (v_id, m.id, m.name_en, m.name_hi, r.qty, m.price, coalesce(r.jain, false) and m.jain = 1, m.station);
    v_sum := v_sum + m.price * r.qty;
  end loop;

  if p_kind = 'delivery' then
    if v_sum < s.min_order then raise exception 'Minimum order for delivery is ₹%', s.min_order; end if;
    v_fee := case when v_sum >= s.free_delivery_above then 0 else s.delivery_fee end;
  end if;
  update public.online_orders set items_total = v_sum, delivery_fee = v_fee, total = v_sum + v_fee where id = v_id;
  return v_token;
end $$;

-- ---------- customer: track an order ----------
create or replace function public.online_order_status(p_token text) returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('id', o.id, 'kind', o.kind, 'name', o.name, 'address', o.address, 'items_total', o.items_total,
    'delivery_fee', o.delivery_fee, 'total', o.total, 'pay_method', o.pay_method, 'pay_status', o.pay_status, 'eta_minutes', o.eta_minutes,
    'rider', o.rider, 'reject_reason', o.reject_reason, 'created_at', o.created_at, 'accepted_at', o.accepted_at,
    'stage', case when o.status = 'rejected' then 'rejected' when o.status = 'done' then 'done' when o.status = 'out' then 'out'
                  when o.status = 'new' then 'placed'
                  else coalesce((select case k.status when 'ready' then 'ready' when 'served' then 'ready' when 'cooking' then 'cooking' else 'accepted' end
                                 from public.orders k where k.online_id = o.id order by k.id desc limit 1), 'accepted') end,
    'items', (select jsonb_agg(jsonb_build_object('item_id', i.item_id, 'qty', i.qty, 'price', i.price, 'jain', i.jain) order by i.id) from public.online_order_items i where i.online_id = o.id))
  from public.online_orders o where o.token = p_token
$$;

create or replace function public.online_claim_paid(p_token text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  update public.online_orders set pay_status = 'claimed' where token = p_token and pay_method = 'upi' and pay_status = 'pending' and status <> 'rejected';
end $$;

-- ---------- staff ----------
create or replace function public.online_accept(p_id bigint, p_eta int) returns void
language plpgsql security definer set search_path = '' as $$
declare o public.online_orders; v_order bigint;
begin
  perform public.require_role(array['owner','manager','waiter']);
  select * into o from public.online_orders where id = p_id for update;
  if not found or o.status <> 'new' then raise exception 'Order already handled'; end if;
  if p_eta is null or p_eta not between 5 and 180 then raise exception 'Choose a time'; end if;
  insert into public.orders(table_no, round, status, paid, subtotal, customer_id, customer_name, online_id)
  values ('ONLINE', 1, 'new', false, o.items_total, o.customer_id, o.name, o.id) returning id into v_order;
  insert into public.order_items(order_id, item_id, name_en, name_hi, qty, price, jain, is_deal, station)
  select v_order, i.item_id, i.name_en, i.name_hi, i.qty, i.price, i.jain, false, i.station from public.online_order_items i where i.online_id = o.id;
  update public.online_orders set status = 'accepted', eta_minutes = p_eta, accepted_at = now() where id = p_id;
end $$;

create or replace function public.online_reject(p_id bigint, p_reason text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.require_role(array['owner','manager','waiter']);
  update public.online_orders set status = 'rejected', reject_reason = left(nullif(trim(coalesce(p_reason, '')), ''), 200), done_at = now()
  where id = p_id and status in ('new','accepted');
  if not found then raise exception 'Order already handled'; end if;
  update public.orders set status = 'cancelled' where online_id = p_id and not paid;
end $$;

create or replace function public.online_dispatch(p_id bigint, p_rider text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.require_role(array['owner','manager','waiter']);
  update public.online_orders set status = 'out', rider = left(nullif(trim(coalesce(p_rider, '')), ''), 60), out_at = now()
  where id = p_id and status = 'accepted' and kind = 'delivery';
  if not found then raise exception 'Order is not ready to send'; end if;
  update public.orders set status = 'served' where online_id = p_id and status <> 'cancelled';
end $$;

-- Delivered / picked up and paid: closes the kitchen ticket, records the sale, adds points
create or replace function public.online_complete(p_id bigint, p_method text) returns int
language plpgsql security definer set search_path = '' as $$
declare o public.online_orders; v_items jsonb;
begin
  perform public.require_role(array['owner','manager','waiter']);
  if p_method not in ('cash','upi') then raise exception 'Choose how the customer paid'; end if;
  select * into o from public.online_orders where id = p_id for update;
  if not found or o.status not in ('accepted','out') then raise exception 'Order already handled'; end if;
  if o.kind = 'delivery' and o.status <> 'out' then raise exception 'Send the order out first'; end if;
  select coalesce(jsonb_agg(jsonb_build_object('item_id', i.item_id, 'qty', i.qty, 'price', i.price)), '[]'::jsonb) into v_items from public.online_order_items i where i.online_id = p_id;
  insert into public.payments(table_no, total, method, phone, items, received_by, subtotal, discount, points_used, channel)
  values ((case o.kind when 'delivery' then 'D' else 'TA' end) || o.id, o.total, p_method, o.phone, v_items, (select auth.uid()), o.total, 0, 0, o.kind);
  update public.orders set paid = true, status = case when status = 'cancelled' then status else 'served' end where online_id = p_id;
  update public.online_orders set status = 'done', pay_status = 'paid', done_at = now() where id = p_id;
  update public.customers set visits = visits + 1, last_visit = now(), total_spent = total_spent + o.total,
         points = points + (o.total / 100) * 5 where id = o.customer_id;
  return o.total;
end $$;

-- Owner / manager can pause new online orders in a rush
create or replace function public.set_online_paused(p_paused boolean) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.require_role(array['owner','manager']);
  update public.settings set online_paused = coalesce(p_paused, false) where id = 1;
end $$;

-- expenses: rider / delivery cost
alter table public.expenses drop constraint if exists expenses_category_check;
alter table public.expenses add constraint expenses_category_check check (category in ('rent','salary','electricity','gas','water','internet','marketing','maintenance','packaging','cleaning','commission','tax','delivery','other'));

-- realtime for the staff Online screen
do $$ begin
  begin alter publication supabase_realtime add table public.online_orders; exception when duplicate_object then null; end;
end $$;

revoke all on function public.place_online_order(text,jsonb,text,text,numeric,numeric,text,text,text,text,int,int,text,text), public.online_order_status(text), public.online_claim_paid(text) from public;
grant execute on function public.place_online_order(text,jsonb,text,text,numeric,numeric,text,text,text,text,int,int,text,text), public.online_order_status(text), public.online_claim_paid(text) to anon, authenticated;
revoke all on function public.online_accept(bigint,int), public.online_reject(bigint,text), public.online_dispatch(bigint,text), public.online_complete(bigint,text), public.set_online_paused(boolean) from public, anon;
grant execute on function public.online_accept(bigint,int), public.online_reject(bigint,text), public.online_dispatch(bigint,text), public.online_complete(bigint,text), public.set_online_paused(boolean) to authenticated;
revoke all on function public.km_between(numeric,numeric,numeric,numeric) from public;
grant execute on function public.km_between(numeric,numeric,numeric,numeric) to anon, authenticated;

-- sales split by channel for the owner's profit & loss
create or replace function public.owner_channel_sales(p_from date, p_to date) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare r jsonb;
begin
  perform public.require_role(array['owner']);
  select coalesce(jsonb_object_agg(channel, jsonb_build_object('bills', n, 'sales', amt)), '{}'::jsonb) into r from (
    select channel, count(*) n, sum(total) amt from public.payments
    where (created_at at time zone 'Asia/Kolkata')::date between p_from and p_to group by channel) x;
  return r;
end $$;
revoke all on function public.owner_channel_sales(date,date) from public, anon;
grant execute on function public.owner_channel_sales(date,date) to authenticated;
