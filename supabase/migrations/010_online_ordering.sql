-- 010: Annapurna's own online ordering (delivery + takeaway), no aggregator commission.
--      Orders flow into the same kitchen board, stock, customer data, loyalty points and profit & loss.

-- ---------- settings ----------
alter table public.settings
  add column if not exists online_on boolean not null default true,
  add column if not exists delivery_on boolean not null default true,
  add column if not exists takeaway_on boolean not null default true,
  add column if not exists delivery_km numeric(5,2) not null default 5,
  add column if not exists delivery_fee int not null default 30,
  add column if not exists free_delivery_above int not null default 499,
  add column if not exists min_order int not null default 199,
  add column if not exists prep_minutes int not null default 25,
  add column if not exists lat numeric(9,6) default 22.753495,
  add column if not exists lng numeric(9,6) default 75.897054;
update public.settings set lat = coalesce(lat, 22.753495), lng = coalesce(lng, 75.897054) where id = 1;

-- ---------- online orders ----------
create table if not exists public.online_orders (
  id bigint generated always as identity primary key,
  token text not null unique default replace(gen_random_uuid()::text, '-', ''),
  mode text not null check (mode in ('delivery','takeaway')),
  status text not null default 'pending' check (status in ('pending','accepted','rejected','out','delivered','picked','cancelled')),
  customer_id uuid references public.customers(id),
  name text not null,
  phone text not null,
  address text check (address is null or char_length(address) <= 300),
  landmark text check (landmark is null or char_length(landmark) <= 120),
  lat numeric(9,6),
  lng numeric(9,6),
  distance_km numeric(6,2),
  pay text not null check (pay in ('cash','upi')),
  note text check (note is null or char_length(note) <= 300),
  subtotal int not null default 0,
  delivery_fee int not null default 0,
  discount int not null default 0,
  points_used int not null default 0,
  total int not null default 0,
  offer_id bigint references public.offers(id),
  offer_code text,
  reject_reason text check (reject_reason is null or char_length(reject_reason) <= 200),
  paid_method text,
  handled_by text,
  created_at timestamptz not null default now(),
  accepted_at timestamptz,
  out_at timestamptz,
  done_at timestamptz
);
create index if not exists online_orders_status_idx on public.online_orders(status, created_at desc);
create index if not exists online_orders_phone_idx on public.online_orders(phone);
alter table public.online_orders enable row level security;
create policy "staff see online orders" on public.online_orders for select to authenticated using ((select public.is_staff()));
alter publication supabase_realtime add table public.online_orders;

-- kitchen orders can now belong to an online order instead of a table
alter table public.orders alter column table_no drop not null;
alter table public.orders add column if not exists online_id bigint references public.online_orders(id);
alter table public.orders drop constraint if exists orders_table_or_online;
alter table public.orders add constraint orders_table_or_online check (table_no is not null or online_id is not null);
create index if not exists orders_online_idx on public.orders(online_id);

-- payments know which channel the money came from
alter table public.payments alter column table_no drop not null;
alter table public.payments add column if not exists channel text not null default 'dine';
alter table public.payments drop constraint if exists payments_channel_check;
alter table public.payments add constraint payments_channel_check check (channel in ('dine','delivery','takeaway'));
alter table public.payments add column if not exists online_id bigint references public.online_orders(id);
alter table public.offer_redemptions alter column table_no drop not null;

-- delivery cost (rider, fuel) as an expense type
alter table public.expenses drop constraint if exists expenses_category_check;
alter table public.expenses add constraint expenses_category_check check (category in ('rent','salary','electricity','gas','water','internet','marketing','maintenance','packaging','cleaning','commission','tax','delivery','other'));

-- ---------- helpers ----------
create or replace function public.km_between(a_lat numeric, a_lng numeric, b_lat numeric, b_lng numeric) returns numeric
language sql immutable set search_path = '' as $$
  select round((6371 * 2 * asin(sqrt(power(sin(radians((b_lat - a_lat)::float8 / 2)), 2)
         + cos(radians(a_lat::float8)) * cos(radians(b_lat::float8)) * power(sin(radians((b_lng - a_lng)::float8 / 2)), 2))))::numeric, 2)
$$;

-- Price an online cart on the server (never trust the phone). Internal only.
create or replace function public.online_calc(p_mode text, p_items jsonb, p_phone text, p_code text, p_use_points boolean, p_lat numeric, p_lng numeric)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare s public.settings; r record; m public.menu_items; v_sub int := 0; v_items jsonb := '[]'::jsonb; v_err text; v_km numeric;
  v_fee int := 0; v_off public.offers; v_disc int := 0; v_msg text; v_code text := upper(nullif(trim(coalesce(p_code, '')), ''));
  v_phone text := nullif(regexp_replace(coalesce(p_phone, ''), '\D', '', 'g'), ''); v_pts int := 0; v_used int := 0;
  v_now time := (now() at time zone 'Asia/Kolkata')::time; v_today date := (now() at time zone 'Asia/Kolkata')::date;
begin
  select * into s from public.settings where id = 1;
  if p_mode not in ('delivery','takeaway') then raise exception 'Choose delivery or takeaway'; end if;
  if jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) not between 1 and 30 then raise exception 'Add something to your order'; end if;
  for r in select * from jsonb_to_recordset(p_items) as x(item_id text, qty int, jain boolean) loop
    select * into m from public.menu_items where id = r.item_id and available;
    if not found then raise exception 'Sorry, % is not available right now', r.item_id; end if;
    if r.qty is null or r.qty < 1 or r.qty > 20 then raise exception 'Invalid quantity'; end if;
    v_sub := v_sub + m.price * r.qty;
    v_items := v_items || jsonb_build_object('item_id', m.id, 'qty', r.qty, 'price', m.price, 'jain', coalesce(r.jain, false) and m.jain = 1,
                                             'name_en', m.name_en, 'name_hi', m.name_hi, 'station', m.station);
  end loop;
  if not s.online_on or (p_mode = 'delivery' and not s.delivery_on) or (p_mode = 'takeaway' and not s.takeaway_on) then v_err := 'off';
  elsif v_now < s.open_time or v_now > s.close_time - interval '30 minutes' then v_err := 'closed';
  end if;
  if p_mode = 'delivery' then
    if p_lat is not null and p_lng is not null and s.lat is not null then v_km := public.km_between(s.lat, s.lng, p_lat, p_lng); end if;
    if v_err is null and v_km is not null and v_km > s.delivery_km then v_err := 'far'; end if;
    if v_err is null and v_sub < s.min_order then v_err := 'min_order'; end if;
    v_fee := case when v_sub >= s.free_delivery_above then 0 else s.delivery_fee end;
  end if;
  if v_code is not null then
    select * into v_off from public.offers where code = v_code;
    if not found or not v_off.active then v_msg := 'invalid';
    elsif v_today < v_off.valid_from or (v_off.valid_to is not null and v_today > v_off.valid_to) then v_msg := 'expired';
    elsif v_sub < v_off.min_bill then v_msg := 'min_bill';
    elsif v_off.once_per_customer and v_phone is not null and exists(select 1 from public.offer_redemptions x where x.offer_id = v_off.id and x.phone = v_phone) then v_msg := 'used';
    else
      v_disc := case when v_off.kind = 'flat' then v_off.value else (v_sub * v_off.value) / 100 end;
      if v_off.max_discount is not null then v_disc := least(v_disc, v_off.max_discount); end if;
      v_disc := least(v_disc, v_sub);
    end if;
  end if;
  if v_phone is not null then select coalesce(points, 0) into v_pts from public.customers where phone = v_phone; end if;
  v_pts := coalesce(v_pts, 0);
  if coalesce(p_use_points, false) then v_used := least((v_pts / 100) * 100, ((v_sub - v_disc) / 100) * 100); end if;
  return jsonb_build_object('items', v_items, 'subtotal', v_sub, 'delivery_fee', v_fee, 'discount', v_disc,
    'offer_id', case when v_disc > 0 then v_off.id end, 'offer_code', case when v_disc > 0 then v_off.code end,
    'offer_title', case when v_disc > 0 then v_off.title end, 'offer_error', v_msg, 'min_bill', case when v_msg = 'min_bill' then v_off.min_bill end,
    'points', v_pts, 'points_used', v_used, 'total', v_sub - v_disc - v_used + v_fee,
    'distance_km', v_km, 'error', v_err, 'min_order', s.min_order, 'delivery_km', s.delivery_km,
    'free_delivery_above', s.free_delivery_above, 'prep_minutes', s.prep_minutes);
end $$;
revoke all on function public.online_calc(text,jsonb,text,text,boolean,numeric,numeric) from public, anon, authenticated;

-- Guest: price preview for the checkout screen
create or replace function public.online_quote(p_mode text, p_items jsonb, p_phone text default null, p_code text default null, p_use_points boolean default false, p_lat numeric default null, p_lng numeric default null)
returns jsonb language sql stable security definer set search_path = '' as $$
  select public.online_calc(p_mode, p_items, p_phone, p_code, p_use_points, p_lat, p_lng) - 'offer_id' - 'items'
$$;

-- Guest: place the order. Returns the tracking token.
create or replace function public.place_online_order(p_mode text, p_items jsonb, p_name text, p_phone text, p_address text default null, p_landmark text default null,
  p_lat numeric default null, p_lng numeric default null, p_pay text default 'cash', p_note text default null, p_code text default null, p_use_points boolean default false,
  p_bday_day int default null, p_bday_month int default null, p_source text default null, p_campaign text default null)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare c jsonb; v_phone text := regexp_replace(coalesce(p_phone, ''), '\D', '', 'g'); v_cust uuid; v_id bigint; v_token text; v_order bigint; i jsonb;
begin
  if char_length(v_phone) = 12 and left(v_phone, 2) = '91' then v_phone := right(v_phone, 10); end if;
  c := public.online_calc(p_mode, p_items, v_phone, p_code, p_use_points, p_lat, p_lng);
  if c->>'error' = 'off' then raise exception 'Online orders are paused right now. Please call us.'; end if;
  if c->>'error' = 'closed' then raise exception 'We are closed for online orders right now.'; end if;
  if c->>'error' = 'far' then raise exception 'Sorry, this address is outside our delivery area (% km).', c->>'delivery_km'; end if;
  if c->>'error' = 'min_order' then raise exception 'Minimum order for delivery is ₹%', c->>'min_order'; end if;
  if c->>'offer_error' = 'invalid' then raise exception 'This offer code is not valid'; end if;
  if c->>'offer_error' = 'expired' then raise exception 'This offer has expired'; end if;
  if c->>'offer_error' = 'min_bill' then raise exception 'Order is below the minimum for this offer'; end if;
  if c->>'offer_error' = 'used' then raise exception 'You have already used this offer'; end if;
  if p_pay not in ('cash','upi') then raise exception 'Choose how you will pay'; end if;
  if p_mode = 'delivery' and char_length(trim(coalesce(p_address, ''))) < 8 then raise exception 'Please enter your full delivery address'; end if;
  if v_phone !~ '^[6-9][0-9]{9}$' then raise exception 'Please enter a valid 10-digit mobile number'; end if;
  if (select count(*) from public.online_orders where phone = v_phone and status in ('pending','accepted','out')) >= 2 then
    raise exception 'You already have 2 orders in progress. Please wait for them or call us.';
  end if;
  v_cust := public.upsert_customer(p_name, v_phone, true, p_bday_day, p_bday_month, p_source, p_campaign);
  insert into public.online_orders(mode, customer_id, name, phone, address, landmark, lat, lng, distance_km, pay, note,
       subtotal, delivery_fee, discount, points_used, total, offer_id, offer_code)
  values (p_mode, v_cust, trim(p_name), v_phone, case when p_mode = 'delivery' then trim(p_address) end, nullif(trim(coalesce(p_landmark, '')), ''),
       case when p_mode = 'delivery' then p_lat end, case when p_mode = 'delivery' then p_lng end, (c->>'distance_km')::numeric, p_pay, nullif(trim(coalesce(p_note, '')), ''),
       (c->>'subtotal')::int, (c->>'delivery_fee')::int, (c->>'discount')::int, (c->>'points_used')::int, (c->>'total')::int, (c->>'offer_id')::bigint, c->>'offer_code')
  returning id, token into v_id, v_token;
  insert into public.orders(table_no, round, customer_id, customer_name, online_id, subtotal) values (null, 1, v_cust, trim(p_name), v_id, (c->>'subtotal')::int)
  returning id into v_order;
  for i in select * from jsonb_array_elements(c->'items') loop
    insert into public.order_items(order_id, item_id, name_en, name_hi, qty, price, jain, is_deal, station)
    values (v_order, i->>'item_id', i->>'name_en', i->>'name_hi', (i->>'qty')::int, (i->>'price')::int, (i->>'jain')::boolean, false, i->>'station');
  end loop;
  return jsonb_build_object('token', v_token, 'code', case when p_mode = 'delivery' then 'D-' else 'T-' end || v_id, 'total', (c->>'total')::int);
end $$;

-- Guest: live status of an online order
create or replace function public.online_order_status(p_token text) returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('code', case when o.mode = 'delivery' then 'D-' else 'T-' end || o.id, 'mode', o.mode, 'status', o.status,
    'kitchen', (select k.status from public.orders k where k.online_id = o.id order by k.id limit 1),
    'items', (select jsonb_agg(jsonb_build_object('item_id', i.item_id, 'qty', i.qty, 'price', i.price, 'jain', i.jain) order by i.id)
              from public.order_items i join public.orders k on k.id = i.order_id where k.online_id = o.id),
    'subtotal', o.subtotal, 'delivery_fee', o.delivery_fee, 'discount', o.discount, 'points_used', o.points_used, 'total', o.total, 'pay', o.pay,
    'address', o.address, 'created_at', o.created_at, 'accepted_at', o.accepted_at, 'out_at', o.out_at, 'done_at', o.done_at,
    'reject_reason', o.reject_reason, 'prep_minutes', (select prep_minutes from public.settings where id = 1))
  from public.online_orders o where o.token = p_token
$$;

-- Guest: cancel while the restaurant has not accepted yet
create or replace function public.guest_cancel_online(p_token text) returns void
language plpgsql security definer set search_path = '' as $$
declare v_id bigint;
begin
  update public.online_orders set status = 'cancelled', done_at = now() where token = p_token and status = 'pending' returning id into v_id;
  if v_id is null then raise exception 'This order is already accepted. Please call us to change it.'; end if;
  update public.orders set status = 'cancelled' where online_id = v_id;
end $$;

-- Staff: accept / reject / out for delivery / cancel
create or replace function public.online_update(p_id bigint, p_status text, p_reason text default null) returns void
language plpgsql security definer set search_path = '' as $$
declare o public.online_orders; v_who text := public.actor_name();
begin
  perform public.require_role(array['owner','manager','waiter']);
  select * into o from public.online_orders where id = p_id for update;
  if not found then raise exception 'Order not found'; end if;
  if p_status = 'accepted' and o.status = 'pending' then
    update public.online_orders set status = 'accepted', accepted_at = now(), handled_by = v_who where id = p_id;
  elsif p_status = 'rejected' and o.status = 'pending' then
    if char_length(trim(coalesce(p_reason, ''))) < 3 then raise exception 'Write a short reason for the customer'; end if;
    update public.online_orders set status = 'rejected', reject_reason = trim(p_reason), done_at = now(), handled_by = v_who where id = p_id;
    update public.orders set status = 'cancelled' where online_id = p_id;
  elsif p_status = 'out' and o.status = 'accepted' and o.mode = 'delivery' then
    update public.online_orders set status = 'out', out_at = now() where id = p_id;
  elsif p_status = 'cancelled' and o.status in ('accepted','out') then
    perform public.require_role(array['owner','manager']);
    update public.online_orders set status = 'cancelled', reject_reason = nullif(trim(coalesce(p_reason, '')), ''), done_at = now(), handled_by = v_who where id = p_id;
    update public.orders set status = 'cancelled' where online_id = p_id;
  else
    raise exception 'This order cannot move from % to %', o.status, p_status;
  end if;
end $$;

-- Staff: delivered / picked up and paid. Books the sale, points and offer like a table bill.
create or replace function public.complete_online(p_id bigint, p_method text) returns int
language plpgsql security definer set search_path = '' as $$
declare o public.online_orders; v_pts int := 0; v_used int; v_total int; v_items jsonb;
begin
  perform public.require_role(array['owner','manager','waiter']);
  if p_method not in ('cash','upi') then raise exception 'Choose cash or UPI'; end if;
  select * into o from public.online_orders where id = p_id for update;
  if not found then raise exception 'Order not found'; end if;
  if o.status not in ('accepted','out') then raise exception 'Accept the order first'; end if;
  select coalesce(points, 0) into v_pts from public.customers where id = o.customer_id;
  v_used := least(o.points_used, (coalesce(v_pts, 0) / 100) * 100);
  v_total := o.subtotal - o.discount - v_used + o.delivery_fee;
  select coalesce(jsonb_agg(jsonb_build_object('item_id', i.item_id, 'qty', i.qty, 'price', i.price)), '[]'::jsonb) into v_items
    from public.order_items i join public.orders k on k.id = i.order_id where k.online_id = o.id and k.status <> 'cancelled';
  insert into public.payments(table_no, total, method, phone, items, received_by, subtotal, discount, offer_code, points_used, channel, online_id)
  values (null, v_total, p_method, o.phone, v_items, (select auth.uid()), o.subtotal + o.delivery_fee, o.discount, o.offer_code, v_used, o.mode, o.id);
  if o.offer_id is not null and o.discount > 0 then
    insert into public.offer_redemptions(offer_id, phone, table_no, discount) values (o.offer_id, o.phone, null, o.discount);
  end if;
  update public.customers set points = greatest(points - v_used, 0) + (v_total / 100) * 5, visits = visits + 1, last_visit = now(), total_spent = total_spent + v_total
    where id = o.customer_id;
  update public.orders set paid = true, status = case when status = 'cancelled' then status else 'served' end where online_id = o.id;
  update public.online_orders set status = case when o.mode = 'delivery' then 'delivered' else 'picked' end, done_at = now(), paid_method = p_method,
         points_used = v_used, total = v_total, handled_by = public.actor_name() where id = o.id;
  return v_total;
end $$;

-- Profit & loss gets a sales split by channel (dine-in / delivery / takeaway)
do $$ declare def text; begin
  def := pg_get_functiondef('public.owner_report(date,date)'::regprocedure);
  if def not like '%''channels''%' then
    def := replace(def, '''stock_value'', ', '''channels'', coalesce((select jsonb_object_agg(ch, amt) from (select channel ch, sum(total) amt from public.payments where (created_at at time zone ''Asia/Kolkata'')::date between v_from and v_to group by channel) x), ''{}''::jsonb), ''stock_value'', ');
    execute def;
  end if;
end $$;

revoke all on function public.online_quote(text,jsonb,text,text,boolean,numeric,numeric), public.place_online_order(text,jsonb,text,text,text,text,numeric,numeric,text,text,text,boolean,int,int,text,text),
  public.online_order_status(text), public.guest_cancel_online(text), public.online_update(bigint,text,text), public.complete_online(bigint,text) from public;
grant execute on function public.online_quote(text,jsonb,text,text,boolean,numeric,numeric), public.place_online_order(text,jsonb,text,text,text,text,numeric,numeric,text,text,text,boolean,int,int,text,text),
  public.online_order_status(text), public.guest_cancel_online(text) to anon, authenticated;
grant execute on function public.online_update(bigint,text,text), public.complete_online(bigint,text) to authenticated;
