-- 043: speed. The staff app used to make 9 requests per refresh (and 17 more for the owner's extras every 25 s);
-- they queued at the API and each took 100-600 ms. Now one request each. SECURITY INVOKER, so every table's
-- row-level security applies exactly as it did for the separate requests.
create or replace function public.staff_core(p_day timestamptz default null)
 returns jsonb language plpgsql stable security invoker set search_path to ''
as $$
declare r text := public.my_role(); v_day timestamptz := coalesce(p_day, (date_trunc('day', now() at time zone 'Asia/Kolkata')) at time zone 'Asia/Kolkata'); kh jsonb := '[]';
begin
  if r is null then raise exception 'Not allowed'; end if;
  if r in ('owner','manager','kitchen') then begin kh := coalesce(public.kitchen_history(), '[]'); exception when others then kh := '[]'; end; end if;
  return jsonb_build_object(
    'orders', (select coalesce(jsonb_agg(to_jsonb(x) order by x.id), '[]') from (
        select o.id, o.table_no, o.round, o.status, o.paid, o.subtotal, o.created_at, o.customer_name, o.customer_id, o.online_id,
          (select coalesce(jsonb_agg(jsonb_build_object('id',i.id,'item_id',i.item_id,'name_en',i.name_en,'name_hi',i.name_hi,'qty',i.qty,'price',i.price,'jain',i.jain,
                 'is_deal',i.is_deal,'station',i.station,'done',i.done,'pass',i.pass,'pack',i.pack) order by i.id), '[]') from public.order_items i where i.order_id = o.id) order_items
        from public.orders o where not o.paid and o.status <> 'cancelled') x),
    'kpaid', (select coalesce(jsonb_agg(to_jsonb(x) order by x.id), '[]') from (
        select o.id, o.table_no, o.round, o.status, o.paid, o.subtotal, o.created_at, o.customer_name, o.customer_id, o.online_id,
          (select coalesce(jsonb_agg(jsonb_build_object('id',i.id,'item_id',i.item_id,'name_en',i.name_en,'name_hi',i.name_hi,'qty',i.qty,'price',i.price,'jain',i.jain,
                 'is_deal',i.is_deal,'station',i.station,'done',i.done,'pass',i.pass,'pack',i.pack) order by i.id), '[]') from public.order_items i where i.order_id = o.id) order_items
        from public.orders o where o.paid and o.status in ('new','cooking','ready') and o.created_at >= now() - interval '1 day') x),
    'calls', (select coalesce(jsonb_agg(to_jsonb(c) order by c.id), '[]') from public.calls c where c.resolved_at is null),
    'pays', (select coalesce(jsonb_agg(to_jsonb(p) order by p.id), '[]') from public.payments p where p.created_at >= v_day),
    'books', (select coalesce(jsonb_agg(to_jsonb(b) order by b.booking_at), '[]') from (select * from public.bookings where booking_at >= now() - interval '3 days' order by booking_at limit 500) b),
    'online', (select coalesce(jsonb_agg(to_jsonb(x) order by x.id desc), '[]') from (
        select o.*, (select coalesce(jsonb_agg(jsonb_build_object('item_id',i.item_id,'name_en',i.name_en,'name_hi',i.name_hi,'qty',i.qty,'price',i.price,'jain',i.jain) order by i.id), '[]')
                     from public.online_order_items i where i.online_id = o.id) online_order_items
        from public.online_orders o where o.created_at >= now() - interval '1 day' order by o.id desc limit 300) x),
    'settings', (select to_jsonb(s) from public.settings s where s.id = 1),
    'khist', kh,
    'myShift', (select jsonb_build_object('id', a.id, 'clock_in', a.clock_in) from public.attendance a where a.user_id = (select auth.uid()) and a.clock_out is null order by a.id desc limit 1));
end $$;

create or replace function public.staff_extras()
 returns jsonb language plpgsql volatile security invoker set search_path to ''
as $$
declare r text := public.my_role(); own boolean; j jsonb; v jsonb;
begin
  if r not in ('owner','manager') then raise exception 'Not allowed'; end if;
  own := r = 'owner';
  j := jsonb_build_object(
    'staff', (select coalesce(jsonb_agg(jsonb_build_object('user_id',s.user_id,'name',s.name,'role',s.role,'created_at',s.created_at,'active',s.active,'otp_on',s.otp_on) order by s.created_at), '[]') from public.staff s),
    'stock', (select coalesce(jsonb_agg(jsonb_build_object('id',k.id,'name_en',k.name_en,'name_hi',k.name_hi,'unit',k.unit,'qty',k.qty,'low_at',k.low_at,'updated_at',k.updated_at) order by k.id), '[]') from public.stock_items k),
    'fb', (select coalesce(jsonb_agg(to_jsonb(f) order by f.id desc), '[]') from (select * from public.feedback order by id desc limit 50) f),
    'cust', (select coalesce(jsonb_agg(to_jsonb(c) order by c.last_visit desc nulls last, c.created_at desc), '[]') from (select * from public.customers order by last_visit desc nulls last, created_at desc limit 5000) c),
    'offers', (select coalesce(jsonb_agg(to_jsonb(o) order by o.id desc), '[]') from public.offers o),
    'redeem', (select coalesce(jsonb_agg(jsonb_build_object('offer_id', x.offer_id)), '[]') from public.offer_redemptions x));
  begin v := (select coalesce(jsonb_agg(to_jsonb(d)), '[]') from public.due_list() d); exception when others then v := '[]'; end; j := j || jsonb_build_object('dues', v);
  begin v := (select coalesce(jsonb_agg(to_jsonb(d)), '[]') from public.table_qr_list() d); exception when others then v := '[]'; end; j := j || jsonb_build_object('qr', v);
  begin v := coalesce(public.thali_pass_list(), '[]'); exception when others then v := '[]'; end; j := j || jsonb_build_object('passes', v);
  if own then
    begin v := (select coalesce(jsonb_agg(to_jsonb(d)), '[]') from public.owner_stock_prices() d); exception when others then v := '[]'; end; j := j || jsonb_build_object('prices', v);
    begin v := (select coalesce(jsonb_agg(to_jsonb(d)), '[]') from public.qr_stats() d); exception when others then v := '[]'; end; j := j || jsonb_build_object('qrs', v);
    j := j || jsonb_build_object(
      'subs', (select coalesce(jsonb_agg(jsonb_build_object('phone', p.phone)), '[]') from public.push_subs p),
      'pushLog', (select coalesce(jsonb_agg(to_jsonb(l) order by l.id desc), '[]') from (select * from public.push_log order by id desc limit 10) l),
      'inv', (select coalesce(jsonb_agg(jsonb_build_object('id',i.id,'role',i.role,'name',i.name,'revoked',i.revoked,'used_by',i.used_by,'used_at',i.used_at,'created_at',i.created_at) order by i.id desc), '[]')
              from (select * from public.staff_invites order by id desc limit 50) i),
      'sup', (select coalesce(jsonb_agg(to_jsonb(s) order by s.name), '[]') from public.suppliers s),
      'buys', (select coalesce(jsonb_agg(to_jsonb(x) order by x.bill_date desc, x.id desc), '[]') from (
          select b.*, (select coalesce(jsonb_agg(jsonb_build_object('stock_item_id',pi.stock_item_id,'qty',pi.qty,'rate',pi.rate,'amount',pi.amount) order by pi.id), '[]') from public.purchase_items pi where pi.purchase_id = b.id) purchase_items
          from public.purchases b order by b.bill_date desc, b.id desc limit 2000) x),
      'spay', (select coalesce(jsonb_agg(to_jsonb(p) order by p.paid_on desc), '[]') from (select * from public.supplier_payments order by paid_on desc limit 3000) p));
  end if;
  return j;
end $$;

revoke all on function public.staff_core(timestamptz) from public, anon;
revoke all on function public.staff_extras() from public, anon;
grant execute on function public.staff_core(timestamptz), public.staff_extras() to authenticated;

-- covering indexes the advisor asked for
create index if not exists feedback_customer_idx on public.feedback(customer_id);
create index if not exists thali_pass_uses_item_idx on public.thali_pass_uses(order_item_id);
create index if not exists thali_passes_activated_idx on public.thali_passes(activated_by);
create index if not exists thali_passes_customer_idx on public.thali_passes(customer_id);
