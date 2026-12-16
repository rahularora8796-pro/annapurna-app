-- 027: one table, many customers. Each customer (by mobile number) sees and pays only their own orders.
-- Staff can still settle a whole table, or settle one customer at a time.

-- bill: p_own = only this mobile number's unpaid orders on the table
drop function if exists public.calc_bill(text, text, text, boolean);
create function public.calc_bill(p_table text, p_phone text, p_code text, p_use_points boolean, p_own boolean default false)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare v_sub int; v_disc int := 0; v_off public.offers; v_msg text; v_pts int := 0; v_used int := 0;
        v_phone text := nullif(regexp_replace(coalesce(p_phone, ''), '\D', '', 'g'), ''); v_code text := nullif(upper(trim(coalesce(p_code, ''))), '');
        v_today date := (now() at time zone 'Asia/Kolkata')::date; v_cust uuid;
begin
  if p_own then select id into v_cust from public.customers where phone = v_phone; end if;
  select coalesce(sum(o.subtotal), 0) into v_sub from public.orders o
   where o.table_no = p_table and not o.paid and o.status <> 'cancelled' and (not p_own or o.customer_id = v_cust);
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
end $$;
revoke all on function public.calc_bill(text, text, text, boolean, boolean) from public, anon, authenticated;

-- the customer's bill preview: only their own orders
create or replace function public.guest_bill_preview(p_table text, p_phone text, p_code text, p_use_points boolean)
returns jsonb language sql stable security definer set search_path = '' as $$
  select public.calc_bill(public.guest_table(p_table), p_phone, p_code, p_use_points, true) - 'offer_id'
$$;

-- what the customer's phone shows: only orders placed with this mobile number
drop function if exists public.guest_table_status(text);
create function public.guest_table_status(p_table text, p_phone text default null)
returns jsonb language sql stable security definer set search_path = '' as $$
  with me as (select id, phone from public.customers where phone = nullif(regexp_replace(coalesce(p_phone, ''), '\D', '', 'g'), ''))
  select jsonb_build_object(
    'orders', coalesce((select jsonb_agg(jsonb_build_object('id', o.id, 'round', o.round, 'status', o.status, 'subtotal', o.subtotal,
        'items', (select jsonb_agg(jsonb_build_object('item_id', i.item_id, 'qty', i.qty, 'price', i.price, 'jain', i.jain, 'is_deal', i.is_deal, 'pass', i.pass) order by i.id)
                  from public.order_items i where i.order_id = o.id)) order by o.id)
      from public.orders o where o.table_no = public.guest_table(p_table) and not o.paid and o.status <> 'cancelled'
        and o.customer_id = (select id from me)), '[]'::jsonb),
    'pay_pending', exists(select 1 from public.calls c where c.table_no = public.guest_table(p_table) and c.kind in ('bill','upi') and c.resolved_at is null
        and c.phone = (select phone from me)))
$$;
grant execute on function public.guest_table_status(text, text) to anon, authenticated;

-- asking for the bill: one bill request per customer
create or replace function public.request_payment(p_table text, p_method text, p_phone text, p_code text default null, p_use_points boolean default false)
returns integer language plpgsql security definer set search_path = '' as $$
declare v_kind text := case when p_method = 'upi' then 'upi' else 'bill' end; v_phone text := nullif(regexp_replace(coalesce(p_phone, ''), '\D', '', 'g'), '');
        v_tb text := public.guest_table(p_table); b jsonb;
begin
  if p_method not in ('upi','cash') then raise exception 'Invalid method'; end if;
  if v_phone is null or v_phone !~ '^[6-9][0-9]{9}$' then raise exception 'Invalid phone'; end if;
  if not exists(select 1 from public.orders o join public.customers c on c.id = o.customer_id
                 where o.table_no = v_tb and not o.paid and o.status <> 'cancelled' and c.phone = v_phone) then
    raise exception 'Nothing to pay';
  end if;
  b := public.calc_bill(v_tb, v_phone, p_code, p_use_points, true);
  if (b->>'total')::int = 0 then v_kind := 'bill'; end if;
  update public.calls set kind = v_kind, amount = (b->>'total')::int, offer_code = b->>'offer_code', use_points = coalesce(p_use_points, false)
   where table_no = v_tb and kind in ('bill','upi') and resolved_at is null and phone = v_phone;
  if not found then
    insert into public.calls(table_no, kind, amount, phone, offer_code, use_points)
    values (v_tb, v_kind, (b->>'total')::int, v_phone, b->>'offer_code', coalesce(p_use_points, false));
  end if;
  return (b->>'total')::int;
end $$;

-- staff: settle one customer (p_customer or p_phone) or, with neither, the whole table
drop function if exists public.settle_table(text, text);
create function public.settle_table(p_table text, p_method text, p_phone text default null, p_customer uuid default null)
returns integer language plpgsql security definer set search_path = '' as $$
declare v_items jsonb; v_phone text := nullif(regexp_replace(coalesce(p_phone, ''), '\D', '', 'g'), ''); v_cust uuid := p_customer;
        v_code text; v_use boolean := false; b jsonb; v_total int; v_one boolean;
begin
  perform public.require_role(array['owner','manager','waiter']);
  if p_method not in ('upi','cash') then raise exception 'Invalid method'; end if;
  if v_cust is null and v_phone is not null then select id into v_cust from public.customers where phone = v_phone; if v_cust is null then raise exception 'Nothing to settle'; end if; end if;
  if v_cust is not null and v_phone is null then select phone into v_phone from public.customers where id = v_cust; end if;
  v_one := v_cust is not null;
  if not exists(select 1 from public.orders where table_no = p_table and not paid and status <> 'cancelled' and (not v_one or customer_id = v_cust)) then
    raise exception 'Nothing to settle';
  end if;
  if v_one then
    select offer_code, use_points into v_code, v_use from public.calls
     where table_no = p_table and kind in ('bill','upi') and resolved_at is null and phone = v_phone order by id desc limit 1;
  else
    select phone, offer_code, use_points into v_phone, v_code, v_use from public.calls
     where table_no = p_table and kind in ('bill','upi') and resolved_at is null order by id desc limit 1;
    if v_phone is null then
      select c.phone into v_phone from public.orders o join public.customers c on c.id = o.customer_id
       where o.table_no = p_table and not o.paid order by o.id desc limit 1;
    end if;
  end if;
  b := public.calc_bill(p_table, v_phone, v_code, coalesce(v_use, false), v_one);
  v_total := (b->>'total')::int;
  select coalesce(jsonb_agg(jsonb_build_object('item_id', i.item_id, 'qty', i.qty, 'price', i.price)), '[]'::jsonb) into v_items
    from public.order_items i join public.orders o on o.id = i.order_id
   where o.table_no = p_table and not o.paid and o.status <> 'cancelled' and (not v_one or o.customer_id = v_cust);
  insert into public.payments(table_no, total, method, phone, items, received_by, subtotal, discount, offer_code, points_used)
  values (p_table, v_total, p_method, v_phone, v_items, (select auth.uid()), (b->>'subtotal')::int, (b->>'discount')::int, b->>'offer_code', (b->>'points_used')::int);
  if (b->>'offer_id') is not null then
    insert into public.offer_redemptions(offer_id, phone, table_no, discount) values ((b->>'offer_id')::bigint, v_phone, p_table, (b->>'discount')::int);
  end if;
  update public.orders set paid = true, status = case when status = 'cancelled' then status else 'served' end
   where table_no = p_table and not paid and (not v_one or customer_id = v_cust);
  update public.calls set resolved_at = now()
   where table_no = p_table and kind in ('bill','upi') and resolved_at is null and (not v_one or phone = v_phone);
  if v_phone is not null then
    insert into public.customers(phone, points, visits, last_visit, total_spent) values (v_phone, (v_total / 50) * 5, 1, now(), v_total)
    on conflict (phone) do update set points = greatest(0, public.customers.points - coalesce((b->>'points_spent')::int, 0)) + (v_total / 50) * 5,
      visits = public.customers.visits + 1, last_visit = now(), total_spent = public.customers.total_spent + v_total;
  end if;
  return v_total;
end $$;
revoke all on function public.settle_table(text, text, text, uuid) from public, anon;
grant execute on function public.settle_table(text, text, text, uuid) to authenticated;
