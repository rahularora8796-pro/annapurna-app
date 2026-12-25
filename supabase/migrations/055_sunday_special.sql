-- Sunday Special: menu_items.sun_price applies on Sundays (business day, 8 AM to 8 AM IST)
alter table public.menu_items add column if not exists sun_price int check (sun_price is null or sun_price > 0);
update public.menu_items set sun_price = 149 where id = 'thali1';
CREATE OR REPLACE FUNCTION public.place_order(p_table text, p_items jsonb, p_name text, p_phone text, p_offers boolean DEFAULT false, p_bday_day integer DEFAULT NULL::integer, p_bday_month integer DEFAULT NULL::integer, p_source text DEFAULT NULL::text, p_campaign text DEFAULT NULL::text)
 RETURNS bigint
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_order bigint; v_round int; v_sub int := 0; r record; m public.menu_items; v_price int; v_deal boolean; v_cust uuid;
        s public.settings; v_phone text := regexp_replace(coalesce(p_phone, ''), '\D', '', 'g'); v_today date := public.biz_date(now());
        v_free int; v_left int; v_per int; v_used_today int; v_item bigint; v_need int; v_take int; pp record;
begin
  perform public.require_customer_login();
  if not exists(select 1 from public.restaurant_tables where table_no = public.guest_table(p_table)) then raise exception 'Invalid table'; end if;
  if jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) not between 1 and 60 then raise exception 'Invalid items'; end if;
  if (select count(*) from public.orders where table_no = public.guest_table(p_table) and not paid and status <> 'cancelled') >= 15 then raise exception 'Too many open orders on this table'; end if;
  v_cust := public.upsert_customer(p_name, p_phone, p_offers, p_bday_day, p_bday_month, p_source, p_campaign);
  select count(*) + 1 into v_round from public.orders where table_no = public.guest_table(p_table) and not paid and status <> 'cancelled' and customer_id = v_cust;
  select * into s from public.settings where id = 1;
  insert into public.orders(table_no, round, customer_id, customer_name) values (public.guest_table(p_table), v_round, v_cust, (select c.name from public.customers c where c.id = v_cust)) returning id into v_order;
  for r in select * from jsonb_to_recordset(p_items) as x(item_id text, qty int, jain boolean, deal_from text, pack boolean) loop
    select mi.* into m from public.menu_items mi where mi.id = r.item_id and mi.available and not mi.archived and exists(select 1 from public.categories c where c.id = mi.category_id and not c.archived);
    if not found then raise exception 'Item not available: %', r.item_id; end if;
    if r.qty is null or r.qty < 1 or r.qty > 200 then raise exception 'Invalid quantity'; end if;
    v_price := m.price; v_deal := false;
    if r.deal_from is not null
       and exists(select 1 from public.menu_items x where x.id = r.deal_from and x.pair_item_id = m.id)
       and exists(select 1 from jsonb_to_recordset(p_items) as y(item_id text, deal_from text) where y.item_id = r.deal_from and y.deal_from is null) then
      select x.pair_price into v_price from public.menu_items x where x.id = r.deal_from;
      v_deal := true;
    end if;
    if not v_deal and m.sun_price is not null and extract(isodow from v_today) = 7 then v_price := m.sun_price; end if;
    v_free := 0;
    if s.pass_on and m.id = s.pass_item and not v_deal then
      perform 1 from public.thali_passes where phone = v_phone and status = 'active' and expires_at > now() and used < meals for update;
      select coalesce(sum(meals - used), 0), coalesce(max(per_day), 0) into v_left, v_per from public.thali_passes where phone = v_phone and status = 'active' and expires_at > now() and used < meals;
      select coalesce(sum(u.qty), 0) into v_used_today from public.thali_pass_uses u join public.thali_passes p on p.id = u.pass_id where p.phone = v_phone and u.used_on = v_today;
      v_free := greatest(0, least(r.qty, v_left, v_per - v_used_today));
    end if;
    if v_free > 0 then
      insert into public.order_items(order_id, item_id, name_en, name_hi, qty, price, jain, is_deal, station, pass, pack)
      values (v_order, m.id, m.name_en, m.name_hi, v_free, 0, false, false, m.station, true, coalesce(r.pack, false)) returning id into v_item;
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
      insert into public.order_items(order_id, item_id, name_en, name_hi, qty, price, jain, is_deal, station, pack)
      values (v_order, m.id, m.name_en, m.name_hi, r.qty - v_free, v_price, coalesce(r.jain, false) and m.jain = 1, v_deal, m.station, coalesce(r.pack, false));
      v_sub := v_sub + v_price * (r.qty - v_free);
    end if;
  end loop;
  update public.orders set subtotal = v_sub where id = v_order;
  return v_order;
end $function$
;
