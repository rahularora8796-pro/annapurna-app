-- 022: loyalty points. Earn 5 points on every full ₹50 of the bill; 5 points = ₹1 off (any number of points, up to the bill).
-- points_used stays the rupee discount (reports unchanged); points_spent = points taken from the customer.
CREATE OR REPLACE FUNCTION public.calc_bill(p_table text, p_phone text, p_code text, p_use_points boolean)
 RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO ''
AS $function$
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
  if coalesce(p_use_points, false) then v_used := greatest(0, least(v_pts / 5, v_sub - v_disc)); end if;
  return jsonb_build_object('subtotal', v_sub, 'discount', v_disc, 'offer_id', case when v_disc > 0 then v_off.id end,
    'offer_code', case when v_disc > 0 then v_off.code end, 'offer_title', case when v_disc > 0 then v_off.title end, 'offer_title_hi', case when v_disc > 0 then coalesce(v_off.title_hi, v_off.title) end,
    'offer_error', v_msg, 'min_bill', case when v_msg = 'min_bill' then v_off.min_bill end,
    'points', v_pts, 'points_used', v_used, 'points_spent', v_used * 5, 'total', v_sub - v_disc - v_used);
end $function$;

CREATE OR REPLACE FUNCTION public.settle_table(p_table text, p_method text)
 RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path TO ''
AS $function$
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
    insert into public.customers(phone, points, visits, last_visit, total_spent) values (v_phone, (v_total / 50) * 5, 1, now(), v_total)
    on conflict (phone) do update set points = greatest(0, public.customers.points - coalesce((b->>'points_spent')::int, 0)) + (v_total / 50) * 5,
      visits = public.customers.visits + 1, last_visit = now(), total_spent = public.customers.total_spent + v_total;
  end if;
  return v_total;
end $function$;

CREATE OR REPLACE FUNCTION public.online_complete(p_id bigint, p_method text)
 RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path TO ''
AS $function$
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
         points = points + (o.total / 50) * 5 where id = o.customer_id;
  return o.total;
end $function$;
