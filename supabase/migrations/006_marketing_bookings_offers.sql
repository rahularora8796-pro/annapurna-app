-- Settings the owner can change from the app
create table public.settings(
  id int primary key default 1 check (id = 1),
  open_time time not null default '09:00', close_time time not null default '23:00',
  max_party int not null default 20 check (max_party between 1 and 100),
  phone text, whatsapp text, upi_id text, meta_pixel_id text, ga4_id text,
  address text not null default 'Metro Tower, Scheme No. 54, Vijay Nagar, Indore');
insert into public.settings default values;
alter table public.settings enable row level security;
create policy "settings are public" on public.settings for select to anon, authenticated using (true);
create policy "owner edits settings" on public.settings for update to authenticated
  using ((select public.my_role()) in ('owner','manager')) with check ((select public.my_role()) in ('owner','manager'));

-- Richer customer data for retention and audiences
alter table public.customers
  add column birthday_day smallint check (birthday_day between 1 and 31),
  add column birthday_month smallint check (birthday_month between 1 and 12),
  add column total_spent int not null default 0,
  add column first_source text, add column first_campaign text;

-- Table bookings
create table public.bookings(
  id bigint generated always as identity primary key,
  customer_id uuid references public.customers(id),
  name text not null, phone text not null, guests int not null check (guests between 1 and 100),
  booking_at timestamptz not null, note text check (char_length(note) <= 300),
  status text not null default 'pending' check (status in ('pending','confirmed','seated','cancelled','no_show')),
  source text, campaign text, created_at timestamptz not null default now());
create index bookings_at_idx on public.bookings(booking_at);
create index bookings_customer_idx on public.bookings(customer_id);
alter table public.bookings enable row level security;
create policy "staff see bookings" on public.bookings for select to authenticated using ((select public.is_staff()));

-- Offers / coupon codes
create table public.offers(
  id bigint generated always as identity primary key,
  code text not null unique check (code ~ '^[A-Z0-9]{3,20}$'), title text not null,
  kind text not null check (kind in ('flat','percent')), value int not null check (value > 0),
  min_bill int not null default 0, max_discount int, valid_from date not null default current_date, valid_to date,
  once_per_customer boolean not null default true, active boolean not null default true, created_at timestamptz not null default now());
alter table public.offers enable row level security;
create policy "owner sees offers" on public.offers for select to authenticated using ((select public.my_role()) in ('owner','manager'));
create policy "owner adds offers" on public.offers for insert to authenticated with check ((select public.my_role()) in ('owner','manager'));
create policy "owner edits offers" on public.offers for update to authenticated
  using ((select public.my_role()) in ('owner','manager')) with check ((select public.my_role()) in ('owner','manager'));

create table public.offer_redemptions(
  id bigint generated always as identity primary key,
  offer_id bigint not null references public.offers(id), phone text, table_no text, discount int not null,
  created_at timestamptz not null default now());
create index offer_redemptions_offer_idx on public.offer_redemptions(offer_id, phone);
alter table public.offer_redemptions enable row level security;
create policy "owner sees redemptions" on public.offer_redemptions for select to authenticated using ((select public.my_role()) in ('owner','manager'));

alter table public.calls add column offer_code text, add column use_points boolean not null default false;
alter table public.payments add column subtotal int, add column discount int not null default 0,
  add column offer_code text, add column points_used int not null default 0;

-- Bill calculation shared by preview, payment request and settlement
create function public.calc_bill(p_table text, p_phone text, p_code text, p_use_points boolean) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_sub int; v_disc int := 0; v_off public.offers; v_msg text; v_pts int := 0; v_used int := 0;
        v_phone text := nullif(regexp_replace(coalesce(p_phone, ''), '\D', '', 'g'), ''); v_code text := nullif(upper(trim(coalesce(p_code, ''))), '');
        v_today date := (now() at time zone 'Asia/Kolkata')::date;
begin
  select coalesce(sum(subtotal), 0) into v_sub from public.orders where table_no = p_table and not paid and status <> 'cancelled';
  if v_code is not null then
    select * into v_off from public.offers where code = v_code;
    if not found or not v_off.active then v_msg := 'invalid';
    elsif v_today < v_off.valid_from or (v_off.valid_to is not null and v_today > v_off.valid_to) then v_msg := 'expired';
    elsif v_sub < v_off.min_bill then v_msg := 'min_bill';
    elsif v_off.once_per_customer and v_phone is not null and exists(select 1 from public.offer_redemptions r where r.offer_id = v_off.id and r.phone = v_phone) then v_msg := 'used';
    else
      v_disc := case when v_off.kind = 'flat' then v_off.value else (v_sub * v_off.value) / 100 end;
      if v_off.max_discount is not null then v_disc := least(v_disc, v_off.max_discount); end if;
      v_disc := least(v_disc, v_sub);
    end if;
  end if;
  if v_phone is not null then select coalesce(points, 0) into v_pts from public.customers where phone = v_phone; end if;
  v_pts := coalesce(v_pts, 0);
  if coalesce(p_use_points, false) then v_used := least((v_pts / 100) * 100, ((v_sub - v_disc) / 100) * 100); end if;
  return jsonb_build_object('subtotal', v_sub, 'discount', v_disc, 'offer_id', case when v_disc > 0 then v_off.id end,
    'offer_code', case when v_disc > 0 then v_off.code end, 'offer_title', case when v_disc > 0 then v_off.title end,
    'offer_error', v_msg, 'min_bill', case when v_msg = 'min_bill' then v_off.min_bill end,
    'points', v_pts, 'points_used', v_used, 'total', v_sub - v_disc - v_used);
end $$;
revoke execute on function public.calc_bill(text, text, text, boolean) from public, anon, authenticated;

create function public.guest_bill_preview(p_table text, p_phone text, p_code text, p_use_points boolean) returns jsonb
language sql stable security definer set search_path = '' as $$
  select public.calc_bill(p_table, p_phone, p_code, p_use_points) - 'offer_id'
$$;
grant execute on function public.guest_bill_preview(text, text, text, boolean) to anon, authenticated;

drop function public.request_payment(text, text, text);
create function public.request_payment(p_table text, p_method text, p_phone text, p_code text default null, p_use_points boolean default false) returns int
language plpgsql security definer set search_path = '' as $$
declare v_kind text := case when p_method = 'upi' then 'upi' else 'bill' end; v_phone text := nullif(regexp_replace(coalesce(p_phone, ''), '\D', '', 'g'), ''); b jsonb;
begin
  if p_method not in ('upi','cash') then raise exception 'Invalid method'; end if;
  if v_phone is not null and v_phone !~ '^[6-9][0-9]{9}$' then raise exception 'Invalid phone'; end if;
  b := public.calc_bill(p_table, v_phone, p_code, p_use_points);
  if (b->>'subtotal')::int = 0 then raise exception 'Nothing to pay'; end if;
  update public.calls set kind = v_kind, amount = (b->>'total')::int, phone = v_phone, offer_code = b->>'offer_code', use_points = coalesce(p_use_points, false)
   where table_no = p_table and kind in ('bill','upi') and resolved_at is null;
  if not found then
    insert into public.calls(table_no, kind, amount, phone, offer_code, use_points)
    values (p_table, v_kind, (b->>'total')::int, v_phone, b->>'offer_code', coalesce(p_use_points, false));
  end if;
  return (b->>'total')::int;
end $$;
grant execute on function public.request_payment(text, text, text, text, boolean) to anon, authenticated;

create or replace function public.settle_table(p_table text, p_method text) returns int
language plpgsql security definer set search_path = '' as $$
declare v_items jsonb; v_phone text; v_code text; v_use boolean := false; b jsonb; v_total int;
begin
  perform public.require_role(array['owner','manager','waiter']);
  if p_method not in ('upi','cash') then raise exception 'Invalid method'; end if;
  select phone, offer_code, use_points into v_phone, v_code, v_use from public.calls
   where table_no = p_table and kind in ('bill','upi') and resolved_at is null order by id desc limit 1;
  if v_phone is null then
    select c.phone into v_phone from public.orders o join public.customers c on c.id = o.customer_id
     where o.table_no = p_table and not o.paid order by o.id desc limit 1;
  end if;
  b := public.calc_bill(p_table, v_phone, v_code, coalesce(v_use, false));
  if (b->>'subtotal')::int = 0 then raise exception 'Nothing to settle'; end if;
  v_total := (b->>'total')::int;
  select coalesce(jsonb_agg(jsonb_build_object('item_id', i.item_id, 'qty', i.qty, 'price', i.price)), '[]'::jsonb) into v_items
    from public.order_items i join public.orders o on o.id = i.order_id where o.table_no = p_table and not o.paid and o.status <> 'cancelled';
  insert into public.payments(table_no, total, method, phone, items, received_by, subtotal, discount, offer_code, points_used)
  values (p_table, v_total, p_method, v_phone, v_items, (select auth.uid()), (b->>'subtotal')::int, (b->>'discount')::int, b->>'offer_code', (b->>'points_used')::int);
  if (b->>'offer_id') is not null then
    insert into public.offer_redemptions(offer_id, phone, table_no, discount) values ((b->>'offer_id')::bigint, v_phone, p_table, (b->>'discount')::int);
  end if;
  update public.orders set paid = true, status = case when status = 'cancelled' then status else 'served' end where table_no = p_table and not paid;
  update public.calls set resolved_at = now() where table_no = p_table and kind in ('bill','upi') and resolved_at is null;
  if v_phone is not null then
    insert into public.customers(phone, points, visits, last_visit, total_spent) values (v_phone, (v_total / 100) * 5, 1, now(), v_total)
    on conflict (phone) do update set points = public.customers.points - (b->>'points_used')::int + (v_total / 100) * 5,
      visits = public.customers.visits + 1, last_visit = now(), total_spent = public.customers.total_spent + v_total;
  end if;
  return v_total;
end $$;
revoke execute on function public.settle_table(text, text) from public, anon;
grant execute on function public.settle_table(text, text) to authenticated;

-- Customer upsert shared by orders and bookings
create function public.upsert_customer(p_name text, p_phone text, p_offers boolean, p_bday_day int, p_bday_month int, p_source text, p_campaign text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_id uuid; v_name text := trim(coalesce(p_name, '')); v_phone text := regexp_replace(coalesce(p_phone, ''), '\D', '', 'g');
begin
  if char_length(v_name) not between 2 and 60 then raise exception 'Please enter your name'; end if;
  if v_phone !~ '^[6-9][0-9]{9}$' then raise exception 'Please enter a valid 10-digit mobile number'; end if;
  if p_bday_day is not null and (p_bday_day not between 1 and 31 or p_bday_month is null or p_bday_month not between 1 and 12) then p_bday_day := null; p_bday_month := null; end if;
  insert into public.customers(phone, name, offers_ok, consent_at, birthday_day, birthday_month, first_source, first_campaign)
  values (v_phone, v_name, coalesce(p_offers, false), case when p_offers then now() end, p_bday_day, p_bday_month, left(nullif(p_source, ''), 60), left(nullif(p_campaign, ''), 100))
  on conflict (phone) do update set name = excluded.name,
     offers_ok = public.customers.offers_ok or excluded.offers_ok,
     consent_at = coalesce(public.customers.consent_at, excluded.consent_at),
     birthday_day = coalesce(excluded.birthday_day, public.customers.birthday_day),
     birthday_month = coalesce(excluded.birthday_month, public.customers.birthday_month),
     first_source = coalesce(public.customers.first_source, excluded.first_source),
     first_campaign = coalesce(public.customers.first_campaign, excluded.first_campaign)
  returning id into v_id;
  return v_id;
end $$;
revoke execute on function public.upsert_customer(text, text, boolean, int, int, text, text) from public, anon, authenticated;

drop function public.place_order(text, jsonb, text, text, boolean);
create function public.place_order(p_table text, p_items jsonb, p_name text, p_phone text, p_offers boolean default false,
  p_bday_day int default null, p_bday_month int default null, p_source text default null, p_campaign text default null) returns bigint
language plpgsql security definer set search_path = '' as $$
declare v_order bigint; v_round int; v_sub int := 0; r record; m public.menu_items; v_price int; v_deal boolean; v_cust uuid;
begin
  if not exists(select 1 from public.restaurant_tables where table_no = p_table) then raise exception 'Invalid table'; end if;
  if jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) not between 1 and 30 then raise exception 'Invalid items'; end if;
  select count(*) + 1 into v_round from public.orders where table_no = p_table and not paid and status <> 'cancelled';
  if v_round > 15 then raise exception 'Too many open orders on this table'; end if;
  v_cust := public.upsert_customer(p_name, p_phone, p_offers, p_bday_day, p_bday_month, p_source, p_campaign);
  insert into public.orders(table_no, round, customer_id, customer_name) values (p_table, v_round, v_cust, trim(p_name)) returning id into v_order;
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
grant execute on function public.place_order(text, jsonb, text, text, boolean, int, int, text, text) to anon, authenticated;

create function public.create_booking(p_name text, p_phone text, p_guests int, p_when timestamptz, p_note text,
  p_offers boolean default false, p_bday_day int default null, p_bday_month int default null, p_source text default null, p_campaign text default null) returns bigint
language plpgsql security definer set search_path = '' as $$
declare s public.settings; v_local time; v_cust uuid; v_id bigint; v_phone text := regexp_replace(coalesce(p_phone, ''), '\D', '', 'g');
begin
  select * into s from public.settings where id = 1;
  if p_guests is null or p_guests < 1 or p_guests > s.max_party then raise exception 'For more than % guests please call us', s.max_party; end if;
  if p_when < now() + interval '15 minutes' then raise exception 'Please pick a time at least 15 minutes from now'; end if;
  if p_when > now() + interval '30 days' then raise exception 'Bookings are open for the next 30 days'; end if;
  v_local := (p_when at time zone 'Asia/Kolkata')::time;
  if v_local < s.open_time or v_local > s.close_time - interval '30 minutes' then raise exception 'Please pick a time between % and %', to_char(s.open_time, 'HH12:MI AM'), to_char(s.close_time - interval '30 minutes', 'HH12:MI AM'); end if;
  if (select count(*) from public.bookings where phone = v_phone and status in ('pending','confirmed') and booking_at > now()) >= 3 then raise exception 'You already have 3 upcoming bookings'; end if;
  v_cust := public.upsert_customer(p_name, p_phone, p_offers, p_bday_day, p_bday_month, p_source, p_campaign);
  insert into public.bookings(customer_id, name, phone, guests, booking_at, note, source, campaign)
  values (v_cust, trim(p_name), v_phone, p_guests, p_when, left(nullif(trim(coalesce(p_note, '')), ''), 300), left(nullif(p_source, ''), 60), left(nullif(p_campaign, ''), 100))
  returning id into v_id;
  return v_id;
end $$;
grant execute on function public.create_booking(text, text, int, timestamptz, text, boolean, int, int, text, text) to anon, authenticated;

create function public.set_booking_status(p_id bigint, p_status text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.require_role(array['owner','manager','waiter']);
  if p_status not in ('pending','confirmed','seated','cancelled','no_show') then raise exception 'Invalid status'; end if;
  update public.bookings set status = p_status where id = p_id;
end $$;
revoke execute on function public.set_booking_status(bigint, text) from public, anon;
grant execute on function public.set_booking_status(bigint, text) to authenticated;

alter publication supabase_realtime add table public.bookings;
