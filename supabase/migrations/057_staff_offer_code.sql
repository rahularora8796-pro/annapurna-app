CREATE OR REPLACE FUNCTION public.settle_table_code(p_table text, p_method text, p_phone text DEFAULT NULL::text, p_customer uuid DEFAULT NULL::uuid, p_code text DEFAULT NULL::text)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
  -- staff can type an offer code at the counter: it replaces the one the customer sent ('' = no offer)
  if p_code is not null then v_code := nullif(upper(trim(p_code)), ''); end if;
  if p_method = 'due' and v_phone is null then raise exception 'To keep a bill as due, the customer''s mobile number is needed'; end if;
  b := public.calc_bill(p_table, v_phone, v_code, coalesce(v_use, false), v_one);
  if p_code is not null and v_code is not null and (b->>'offer_error') is not null then
    raise exception '%', case b->>'offer_error' when 'invalid' then 'This offer code is not valid'
      when 'expired' then 'This offer has expired' when 'min_bill' then 'Bill is below the minimum for this offer (' || (b->>'min_bill') || ')'
      when 'used' then 'This customer has already used this offer' else b->>'offer_error' end;
  end if;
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
    insert into public.customers(phone, points, visits, last_visit, total_spent) values (v_phone, (v_total / 50) * 5 * (case when v_total >= 500 then 2 else 1 end), 1, now(), v_total)
    on conflict (phone) do update set points = greatest(0, public.customers.points - coalesce((b->>'points_spent')::int, 0)) + (v_total / 50) * 5 * (case when v_total >= 500 then 2 else 1 end),
      visits = public.customers.visits + 1, last_visit = now(), total_spent = public.customers.total_spent + v_total;
  end if;
  return v_total;
end $function$
;
revoke all on function public.settle_table_code(text, text, text, uuid, text) from public, anon;
grant execute on function public.settle_table_code(text, text, text, uuid, text) to authenticated, service_role;
CREATE OR REPLACE FUNCTION public.staff_bill_preview(p_table text, p_customer uuid DEFAULT NULL::uuid, p_code text DEFAULT NULL::text)
 RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO ''
AS $function$
declare v_cust uuid := p_customer; v_phone text; v_one boolean; v_code text; v_use boolean := false;
begin
  perform public.require_role(array['owner','manager','waiter']);
  v_one := v_cust is not null;
  if v_one then
    select phone into v_phone from public.customers where id = v_cust;
    select offer_code, use_points into v_code, v_use from public.calls where kind in ('bill','upi') and resolved_at is null and phone = v_phone order by id desc limit 1;
  else
    select phone, offer_code, use_points into v_phone, v_code, v_use from public.calls where table_no = p_table and kind in ('bill','upi') and resolved_at is null order by id desc limit 1;
    if v_phone is null then
      select c.phone into v_phone from public.orders o join public.customers c on c.id = o.customer_id where o.table_no = p_table and not o.paid order by o.id desc limit 1;
    end if;
  end if;
  if p_code is not null then v_code := nullif(upper(trim(p_code)), ''); end if;
  return public.calc_bill(p_table, v_phone, v_code, coalesce(v_use, false), v_one);
end $function$;
revoke all on function public.staff_bill_preview(text, uuid, text) from public, anon;
grant execute on function public.staff_bill_preview(text, uuid, text) to authenticated, service_role;
