-- 024: Regular Thali monthly pass (12 Dec 2026, user ka faisla)
-- ₹2,500 = 26 Regular Thali, 30 din mein, din mein 2 tak.
-- Customer app se maangta hai (requested); owner/manager paisa (cash/UPI) milne pe chalu karte hain (active).
-- Table QR se Regular Thali order karne pe usi mobile number ka pass laga to thali ₹0 (order_items.pass = true).
-- Pass ki bikri payments mein channel 'pass' se (P&L mein dikhti hai, points nahi milte).
-- Daam/thali/din/roz ki limit settings mein; har pass kharidte waqt ki shartein apne row mein rakhta hai.

alter table public.settings
  add column if not exists pass_on boolean not null default true,
  add column if not exists pass_item text not null default 'thali0',
  add column if not exists pass_price integer not null default 2500,
  add column if not exists pass_meals integer not null default 26,
  add column if not exists pass_days integer not null default 30,
  add column if not exists pass_per_day integer not null default 2;

alter table public.order_items add column if not exists pass boolean not null default false;

alter table public.payments drop constraint if exists payments_channel_check;
alter table public.payments add constraint payments_channel_check check (channel = any (array['dine_in','delivery','takeaway','pass']));

create table if not exists public.thali_passes (
  id bigserial primary key,
  phone text not null check (phone ~ '^[6-9][0-9]{9}$'),
  name text,
  customer_id uuid references public.customers(id),
  item_id text not null,
  meals integer not null check (meals between 1 and 200),
  used integer not null default 0 check (used >= 0),
  price integer not null check (price >= 0),
  days integer not null check (days between 1 and 366),
  per_day integer not null check (per_day between 1 and 10),
  status text not null default 'requested' check (status in ('requested','active','cancelled')),
  requested_at timestamptz not null default now(),
  paid_at timestamptz,
  paid_method text check (paid_method in ('cash','upi')),
  activated_by uuid references auth.users(id),
  expires_at timestamptz,
  payment_id bigint,
  cancelled_at timestamptz,
  constraint used_le_meals check (used <= meals)
);
create unique index if not exists thali_passes_one_request on public.thali_passes(phone) where status = 'requested';
create index if not exists thali_passes_phone on public.thali_passes(phone, status);

create table if not exists public.thali_pass_uses (
  id bigserial primary key,
  pass_id bigint not null references public.thali_passes(id) on delete cascade,
  order_id bigint not null references public.orders(id) on delete cascade,
  order_item_id bigint references public.order_items(id) on delete set null,
  qty integer not null check (qty between 1 and 20),
  used_on date not null default ((now() at time zone 'Asia/Kolkata')::date),
  created_at timestamptz not null default now()
);
create index if not exists thali_pass_uses_pass on public.thali_pass_uses(pass_id, used_on);
create index if not exists thali_pass_uses_order on public.thali_pass_uses(order_id);

alter table public.thali_passes enable row level security;
alter table public.thali_pass_uses enable row level security;
revoke all on public.thali_passes, public.thali_pass_uses from anon, authenticated;

-- Customer: pass ka haal (mobile number se)
create or replace function public.thali_pass_status(p_phone text)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare s public.settings; v_phone text := regexp_replace(coalesce(p_phone, ''), '\D', '', 'g');
        v_today date := (now() at time zone 'Asia/Kolkata')::date; v_left int; v_exp timestamptz; v_used_today int; v_req boolean; v_per int;
begin
  select * into s from public.settings where id = 1;
  if v_phone !~ '^[6-9][0-9]{9}$' then
    return jsonb_build_object('on', s.pass_on, 'price', s.pass_price, 'meals', s.pass_meals, 'days', s.pass_days, 'per_day', s.pass_per_day, 'item', s.pass_item);
  end if;
  select coalesce(sum(meals - used), 0), max(expires_at), max(per_day) into v_left, v_exp, v_per from public.thali_passes
   where phone = v_phone and status = 'active' and expires_at > now() and used < meals;
  select coalesce(sum(u.qty), 0) into v_used_today from public.thali_pass_uses u join public.thali_passes p on p.id = u.pass_id
   where p.phone = v_phone and u.used_on = v_today;
  v_req := exists(select 1 from public.thali_passes where phone = v_phone and status = 'requested');
  return jsonb_build_object('on', s.pass_on, 'price', s.pass_price, 'meals', s.pass_meals, 'days', s.pass_days, 'per_day', coalesce(v_per, s.pass_per_day), 'item', s.pass_item,
    'requested', v_req, 'left', v_left, 'expires_at', case when v_left > 0 then v_exp end, 'used_today', v_used_today,
    'today_left', case when v_left > 0 then greatest(0, least(v_left, coalesce(v_per, 0) - v_used_today)) else 0 end);
end $$;

-- Customer: pass maangna
create or replace function public.request_thali_pass(p_name text, p_phone text, p_source text default null, p_campaign text default null)
returns bigint language plpgsql security definer set search_path = '' as $$
declare s public.settings; v_cust uuid; v_phone text := regexp_replace(coalesce(p_phone, ''), '\D', '', 'g'); v_id bigint;
begin
  perform public.require_customer_login();
  select * into s from public.settings where id = 1;
  if not s.pass_on then raise exception 'Thali pass is not available right now'; end if;
  v_cust := public.upsert_customer(p_name, p_phone, true, null, null, p_source, p_campaign);
  select id into v_id from public.thali_passes where phone = v_phone and status = 'requested';
  if v_id is not null then
    update public.thali_passes set name = trim(p_name), requested_at = now() where id = v_id;
    return v_id;
  end if;
  insert into public.thali_passes(phone, name, customer_id, item_id, meals, price, days, per_day)
  values (v_phone, trim(p_name), v_cust, s.pass_item, s.pass_meals, s.pass_price, s.pass_days, s.pass_per_day) returning id into v_id;
  perform public.staff_alert(jsonb_build_object('kind', 'pass', 'id', v_id, 'name', trim(p_name), 'amount', s.pass_price));
  return v_id;
end $$;

-- Staff: list
create or replace function public.thali_pass_list()
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare v_today date := (now() at time zone 'Asia/Kolkata')::date;
begin
  perform public.require_role(array['owner','manager']);
  return coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'name', p.name, 'phone', p.phone, 'status',
      case when p.status = 'active' and (p.expires_at <= now() or p.used >= p.meals) then 'ended' else p.status end,
      'meals', p.meals, 'used', p.used, 'price', p.price, 'per_day', p.per_day, 'requested_at', p.requested_at, 'paid_at', p.paid_at,
      'method', p.paid_method, 'expires_at', p.expires_at,
      'used_today', (select coalesce(sum(u.qty), 0) from public.thali_pass_uses u where u.pass_id = p.id and u.used_on = v_today))
    order by case p.status when 'requested' then 0 when 'active' then 1 else 2 end, coalesce(p.expires_at, p.requested_at) desc)
    from public.thali_passes p
    where p.status in ('requested','active') and (p.status = 'requested' or p.expires_at > now() - interval '30 days')
       or (p.status = 'cancelled' and p.cancelled_at > now() - interval '7 days')), '[]'::jsonb);
end $$;

-- Staff: paisa mila, pass chalu
create or replace function public.thali_pass_activate(p_id bigint, p_method text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p public.thali_passes; v_pay bigint;
begin
  perform public.require_role(array['owner','manager']);
  if p_method not in ('cash','upi') then raise exception 'Invalid method'; end if;
  select * into p from public.thali_passes where id = p_id for update;
  if not found then raise exception 'Pass not found'; end if;
  if p.status <> 'requested' then raise exception 'This pass is already %', p.status; end if;
  insert into public.payments(table_no, total, method, phone, items, received_by, subtotal, discount, offer_code, points_used, channel)
  values ('PASS', p.price, p_method, p.phone, jsonb_build_array(jsonb_build_object('item_id', 'thali-pass', 'qty', 1, 'price', p.price)),
          (select auth.uid()), p.price, 0, null, 0, 'pass') returning id into v_pay;
  update public.thali_passes set status = 'active', paid_at = now(), paid_method = p_method, activated_by = (select auth.uid()),
    expires_at = now() + make_interval(days => p.days), payment_id = v_pay where id = p_id;
  update public.customers set total_spent = total_spent + p.price, last_visit = now() where phone = p.phone;
  return jsonb_build_object('id', p_id, 'expires_at', now() + make_interval(days => p.days));
end $$;

-- Staff: counter pe seedha naya pass
create or replace function public.thali_pass_new(p_name text, p_phone text, p_method text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare s public.settings; v_cust uuid; v_phone text := regexp_replace(coalesce(p_phone, ''), '\D', '', 'g'); v_id bigint;
begin
  perform public.require_role(array['owner','manager']);
  select * into s from public.settings where id = 1;
  v_cust := public.upsert_customer(p_name, p_phone, true, null, null, 'counter', null);
  select id into v_id from public.thali_passes where phone = v_phone and status = 'requested';
  if v_id is null then
    insert into public.thali_passes(phone, name, customer_id, item_id, meals, price, days, per_day)
    values (v_phone, trim(p_name), v_cust, s.pass_item, s.pass_meals, s.pass_price, s.pass_days, s.pass_per_day) returning id into v_id;
  end if;
  return public.thali_pass_activate(v_id, p_method);
end $$;

-- Staff: request hatana (owner/manager); chalu pass jisme ek bhi thali nahi li, sirf owner (bikri bhi hatti hai)
create or replace function public.thali_pass_cancel(p_id bigint)
returns void language plpgsql security definer set search_path = '' as $$
declare p public.thali_passes;
begin
  perform public.require_role(array['owner','manager']);
  select * into p from public.thali_passes where id = p_id for update;
  if not found then raise exception 'Pass not found'; end if;
  if p.status = 'requested' then
    update public.thali_passes set status = 'cancelled', cancelled_at = now() where id = p_id;
  elsif p.status = 'active' then
    perform public.require_role(array['owner']);
    if p.used > 0 then raise exception 'Thalis already taken on this pass; it cannot be cancelled'; end if;
    delete from public.payments where id = p.payment_id;
    update public.customers set total_spent = greatest(0, total_spent - p.price) where phone = p.phone;
    update public.thali_passes set status = 'cancelled', cancelled_at = now(), payment_id = null where id = p_id;
  end if;
end $$;

-- Order cancel hua to pass ki thali wapas
create or replace function public.trg_pass_refund_on_cancel()
returns trigger language plpgsql security definer set search_path = '' as $$
declare u record;
begin
  if new.status = 'cancelled' and old.status <> 'cancelled' then
    for u in select pass_id, sum(qty) q from public.thali_pass_uses where order_id = new.id group by pass_id loop
      update public.thali_passes set used = greatest(0, used - u.q) where id = u.pass_id;
    end loop;
    delete from public.thali_pass_uses where order_id = new.id;
  end if;
  return new;
end $$;
drop trigger if exists pass_refund_on_cancel on public.orders;
create trigger pass_refund_on_cancel after update of status on public.orders for each row execute function public.trg_pass_refund_on_cancel();

-- place_order: Regular Thali pe pass
create or replace function public.place_order(p_table text, p_items jsonb, p_name text, p_phone text, p_offers boolean default false, p_bday_day integer default null, p_bday_month integer default null, p_source text default null, p_campaign text default null)
returns bigint language plpgsql security definer set search_path = '' as $$
declare v_order bigint; v_round int; v_sub int := 0; r record; m public.menu_items; v_price int; v_deal boolean; v_cust uuid;
        s public.settings; v_phone text := regexp_replace(coalesce(p_phone, ''), '\D', '', 'g'); v_today date := (now() at time zone 'Asia/Kolkata')::date;
        v_free int; v_left int; v_per int; v_used_today int; v_item bigint; v_need int; v_take int; pp record;
begin
  perform public.require_customer_login();
  if not exists(select 1 from public.restaurant_tables where table_no = public.guest_table(p_table)) then raise exception 'Invalid table'; end if;
  if jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) not between 1 and 30 then raise exception 'Invalid items'; end if;
  select count(*) + 1 into v_round from public.orders where table_no = public.guest_table(p_table) and not paid and status <> 'cancelled';
  if v_round > 15 then raise exception 'Too many open orders on this table'; end if;
  v_cust := public.upsert_customer(p_name, p_phone, p_offers, p_bday_day, p_bday_month, p_source, p_campaign);
  select * into s from public.settings where id = 1;
  insert into public.orders(table_no, round, customer_id, customer_name) values (public.guest_table(p_table), v_round, v_cust, trim(p_name)) returning id into v_order;
  for r in select * from jsonb_to_recordset(p_items) as x(item_id text, qty int, jain boolean, deal_from text) loop
    select mi.* into m from public.menu_items mi where mi.id = r.item_id and mi.available and not mi.archived and exists(select 1 from public.categories c where c.id = mi.category_id and not c.archived);
    if not found then raise exception 'Item not available: %', r.item_id; end if;
    if r.qty is null or r.qty < 1 or r.qty > 20 then raise exception 'Invalid quantity'; end if;
    v_price := m.price; v_deal := false;
    if r.deal_from is not null
       and exists(select 1 from public.menu_items x where x.id = r.deal_from and x.pair_item_id = m.id)
       and exists(select 1 from jsonb_to_recordset(p_items) as y(item_id text, deal_from text) where y.item_id = r.deal_from and y.deal_from is null) then
      select x.pair_price into v_price from public.menu_items x where x.id = r.deal_from;
      v_deal := true;
    end if;
    v_free := 0;
    if s.pass_on and m.id = s.pass_item and not v_deal then
      perform 1 from public.thali_passes where phone = v_phone and status = 'active' and expires_at > now() and used < meals for update;
      select coalesce(sum(meals - used), 0), coalesce(max(per_day), 0) into v_left, v_per from public.thali_passes where phone = v_phone and status = 'active' and expires_at > now() and used < meals;
      select coalesce(sum(u.qty), 0) into v_used_today from public.thali_pass_uses u join public.thali_passes p on p.id = u.pass_id where p.phone = v_phone and u.used_on = v_today;
      v_free := greatest(0, least(r.qty, v_left, v_per - v_used_today));  -- daily limit of the pass itself
    end if;
    if v_free > 0 then
      insert into public.order_items(order_id, item_id, name_en, name_hi, qty, price, jain, is_deal, station, pass)
      values (v_order, m.id, m.name_en, m.name_hi, v_free, 0, false, false, m.station, true) returning id into v_item;
      v_need := v_free;
      for pp in select id, meals - used as left_n from public.thali_passes where phone = v_phone and status = 'active' and expires_at > now() and used < meals order by expires_at, id loop
        exit when v_need = 0;
        v_take := least(v_need, pp.left_n);
        update public.thali_passes set used = used + v_take where id = pp.id;
        insert into public.thali_pass_uses(pass_id, order_id, order_item_id, qty, used_on) values (pp.id, v_order, v_item, v_take, v_today);
        v_need := v_need - v_take;
      end loop;
    end if;
    if r.qty - v_free > 0 then
      insert into public.order_items(order_id, item_id, name_en, name_hi, qty, price, jain, is_deal, station)
      values (v_order, m.id, m.name_en, m.name_hi, r.qty - v_free, v_price, coalesce(r.jain, false) and m.jain = 1, v_deal, m.station);
      v_sub := v_sub + v_price * (r.qty - v_free);
    end if;
  end loop;
  update public.orders set subtotal = v_sub where id = v_order;
  return v_order;
end $$;

-- ₹0 bill (sirf pass ki thali) bhi band ho sake
create or replace function public.request_payment(p_table text, p_method text, p_phone text, p_code text default null, p_use_points boolean default false)
returns integer language plpgsql security definer set search_path = '' as $$
declare v_kind text := case when p_method = 'upi' then 'upi' else 'bill' end; v_phone text := nullif(regexp_replace(coalesce(p_phone, ''), '\D', '', 'g'), ''); b jsonb;
begin
  if p_method not in ('upi','cash') then raise exception 'Invalid method'; end if;
  if v_phone is not null and v_phone !~ '^[6-9][0-9]{9}$' then raise exception 'Invalid phone'; end if;
  b := public.calc_bill(public.guest_table(p_table), v_phone, p_code, p_use_points);
  if (b->>'subtotal')::int = 0 and not exists(select 1 from public.orders where table_no = public.guest_table(p_table) and not paid and status <> 'cancelled') then
    raise exception 'Nothing to pay';
  end if;
  if (b->>'total')::int = 0 then v_kind := 'bill'; end if;
  update public.calls set kind = v_kind, amount = (b->>'total')::int, phone = v_phone, offer_code = b->>'offer_code', use_points = coalesce(p_use_points, false)
   where table_no = public.guest_table(p_table) and kind in ('bill','upi') and resolved_at is null;
  if not found then
    insert into public.calls(table_no, kind, amount, phone, offer_code, use_points)
    values (public.guest_table(p_table), v_kind, (b->>'total')::int, v_phone, b->>'offer_code', coalesce(p_use_points, false));
  end if;
  return (b->>'total')::int;
end $$;

create or replace function public.settle_table(p_table text, p_method text)
returns integer language plpgsql security definer set search_path = '' as $$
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
  if not exists(select 1 from public.orders where table_no = p_table and not paid and status <> 'cancelled') then raise exception 'Nothing to settle'; end if;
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
    insert into public.customers(phone, points, visits, last_visit, total_spent) values (v_phone, (v_total / 50) * 5, 1, now(), v_total)
    on conflict (phone) do update set points = greatest(0, public.customers.points - coalesce((b->>'points_spent')::int, 0)) + (v_total / 50) * 5,
      visits = public.customers.visits + 1, last_visit = now(), total_spent = public.customers.total_spent + v_total;
  end if;
  return v_total;
end $$;

create or replace function public.guest_table_status(p_table text)
returns jsonb language sql stable security definer set search_path = '' as $$
  select jsonb_build_object(
    'orders', coalesce((select jsonb_agg(jsonb_build_object('id', o.id, 'round', o.round, 'status', o.status, 'subtotal', o.subtotal,
        'items', (select jsonb_agg(jsonb_build_object('item_id', i.item_id, 'qty', i.qty, 'price', i.price, 'jain', i.jain, 'is_deal', i.is_deal, 'pass', i.pass) order by i.id)
                  from public.order_items i where i.order_id = o.id)) order by o.id)
      from public.orders o where o.table_no = public.guest_table(p_table) and not o.paid and o.status <> 'cancelled'), '[]'::jsonb),
    'pay_pending', exists(select 1 from public.calls c where c.table_no = public.guest_table(p_table) and c.kind in ('bill','upi') and c.resolved_at is null))
$$;

revoke all on function public.thali_pass_status(text), public.request_thali_pass(text,text,text,text) from public;
grant execute on function public.thali_pass_status(text), public.request_thali_pass(text,text,text,text) to anon, authenticated;
revoke all on function public.thali_pass_list(), public.thali_pass_activate(bigint,text), public.thali_pass_new(text,text,text), public.thali_pass_cancel(bigint) from public, anon;
grant execute on function public.thali_pass_list(), public.thali_pass_activate(bigint,text), public.thali_pass_new(text,text,text), public.thali_pass_cancel(bigint) to authenticated;
revoke all on function public.trg_pass_refund_on_cancel() from public, anon, authenticated;
