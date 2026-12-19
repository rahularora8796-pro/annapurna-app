-- 045: reward points / offer used on a bill were taken off by the server, but the screens showed the plain total
-- (19 Dec, Harish verma T7: ₹1817 − 175 points (₹35) = ₹1782; dashboard and customer still saw ₹1817).
-- Now every open bill request carries its worked-out bill, for the staff app and for the customer.

-- staff: the worked-out bill of every open bill request (owner, manager, waiter)
create or replace function public.open_call_bills()
 returns jsonb language plpgsql stable security definer set search_path to ''
as $$
begin
  if public.my_role() not in ('owner','manager','waiter') then return '{}'::jsonb; end if;
  return coalesce((select jsonb_object_agg(c.id::text, jsonb_build_object(
      'customer_id', (select cu.id from public.customers cu where cu.phone = c.phone),
      'bill', public.calc_bill(c.table_no, c.phone, c.offer_code, coalesce(c.use_points, false), c.phone is not null)))
    from public.calls c where c.kind in ('bill','upi') and c.resolved_at is null), '{}'::jsonb);
end $$;
revoke all on function public.open_call_bills() from public, anon;
grant execute on function public.open_call_bills() to authenticated;

-- staff_core: open calls come with customer_id and bill
do $$ declare d text := pg_get_functiondef('public.staff_core(timestamptz)'::regprocedure);
  a text := $a$'calls', (select coalesce(jsonb_agg(to_jsonb(c) order by c.id), '[]') from public.calls c where c.resolved_at is null),$a$;
  b text := $b$'calls', (select coalesce(jsonb_agg(to_jsonb(c) || coalesce(cb -> (c.id::text), '{}'::jsonb) order by c.id), '[]') from public.calls c where c.resolved_at is null),$b$;
begin
  if (length(d) - length(replace(d, a, ''))) / length(a) <> 1 then raise exception 'staff_core: calls line not found once'; end if;
  d := replace(d, a, b);
  d := replace(d, $x$kh jsonb := '[]';$x$, $x$kh jsonb := '[]'; cb jsonb := '{}';$x$);
  d := replace(d, $y$  return jsonb_build_object($y$, $y$  begin cb := public.open_call_bills(); exception when others then cb := '{}'; end;
  return jsonb_build_object($y$);
  execute d;
end $$;

-- customer: their open bill request with the worked-out bill
create or replace function public.guest_table_status(p_table text, p_phone text default null)
 returns jsonb language sql stable security definer set search_path to ''
as $function$
  with me as (select id, phone from public.customers where phone = nullif(regexp_replace(coalesce(p_phone, ''), '\D', '', 'g'), '')),
  cl as (select c.* from public.calls c where c.kind in ('bill','upi') and c.resolved_at is null and c.phone = (select phone from me) order by c.id desc limit 1)
  select jsonb_build_object(
    'orders', coalesce((select jsonb_agg(jsonb_build_object('id', o.id, 'round', o.round, 'status', o.status, 'subtotal', o.subtotal, 'table_no', o.table_no,
        'items', (select jsonb_agg(jsonb_build_object('item_id', i.item_id, 'qty', i.qty, 'price', i.price, 'jain', i.jain, 'is_deal', i.is_deal, 'pass', i.pass, 'pack', i.pack) order by i.id)
                  from public.order_items i where i.order_id = o.id)) order by o.id)
      from public.orders o where not o.paid and o.status <> 'cancelled' and o.online_id is null
        and o.customer_id = (select id from me)), '[]'::jsonb),
    'pay_pending', exists(select 1 from cl),
    'bill', (select public.calc_bill(cl.table_no, cl.phone, cl.offer_code, coalesce(cl.use_points, false), true) || jsonb_build_object('kind', cl.kind) from cl))
$function$;
