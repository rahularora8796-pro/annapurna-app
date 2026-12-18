-- 037: owner/manager can cancel a whole unpaid order (round) or take some quantity of one item off it.
-- Customers have no way to cancel. Every cancel is recorded in order_cancels; the order total and any open
-- bill request of that customer are recalculated.
create table if not exists public.order_cancels (
  id bigint generated always as identity primary key,
  order_id bigint not null,
  table_no text,
  item_id text,
  name_en text,
  qty integer not null,
  price integer not null default 0,
  whole_order boolean not null default false,
  by_user uuid,
  by_name text,
  created_at timestamptz not null default now()
);
alter table public.order_cancels enable row level security;
drop policy if exists order_cancels_read on public.order_cancels;
create policy order_cancels_read on public.order_cancels for select to authenticated using (public.my_role() in ('owner','manager'));

-- an open "bill / UPI" request of this order's customer shows the new amount
create or replace function public.refresh_pay_call(p_order bigint)
 returns void language plpgsql security definer set search_path to ''
as $function$
declare v_phone text;
begin
  select c.phone into v_phone from public.orders o join public.customers c on c.id = o.customer_id where o.id = p_order;
  if v_phone is null then return; end if;
  update public.calls k set amount = (public.calc_bill(k.table_no, k.phone, k.offer_code, coalesce(k.use_points, false), true)->>'total')::int
   where k.kind in ('bill','upi') and k.resolved_at is null and k.phone = v_phone;
end $function$;
revoke all on function public.refresh_pay_call(bigint) from public, anon, authenticated;

create or replace function public.cancel_order(p_order bigint)
 returns void language plpgsql security definer set search_path to ''
as $function$
declare o public.orders;
begin
  perform public.require_role(array['owner','manager']);
  select * into o from public.orders where id = p_order for update;
  if not found then raise exception 'Order not found'; end if;
  if o.paid then raise exception 'This order is already paid'; end if;
  if o.status = 'cancelled' then return; end if;
  insert into public.order_cancels(order_id, table_no, item_id, name_en, qty, price, whole_order, by_user, by_name)
  select o.id, o.table_no, i.item_id, i.name_en, i.qty, i.price, true, (select auth.uid()), public.actor_name() from public.order_items i where i.order_id = o.id;
  update public.orders set status = 'cancelled' where id = p_order;
  perform public.refresh_pay_call(p_order);
end $function$;

create or replace function public.cancel_order_item(p_item bigint, p_qty integer)
 returns integer language plpgsql security definer set search_path to ''
as $function$
declare i public.order_items; o public.orders; v_left int;
begin
  perform public.require_role(array['owner','manager']);
  select * into i from public.order_items where id = p_item for update;
  if not found then raise exception 'Item not found'; end if;
  select * into o from public.orders where id = i.order_id for update;
  if o.paid then raise exception 'This order is already paid'; end if;
  if o.status = 'cancelled' then raise exception 'This order is already cancelled'; end if;
  if p_qty is null or p_qty < 1 or p_qty > i.qty then raise exception 'Check the quantity'; end if;
  if i.pass then raise exception 'Thali pass meal: cancel the whole order instead'; end if;
  select coalesce(sum(qty), 0) into v_left from public.order_items where order_id = o.id and id <> i.id;
  if p_qty = i.qty and v_left = 0 then   -- the last thing on this order: cancel the order
    perform public.cancel_order(o.id);
    return 0;
  end if;
  insert into public.order_cancels(order_id, table_no, item_id, name_en, qty, price, by_user, by_name)
  values (o.id, o.table_no, i.item_id, i.name_en, p_qty, i.price, (select auth.uid()), public.actor_name());
  if p_qty = i.qty then delete from public.order_items where id = i.id;
  else update public.order_items set qty = qty - p_qty where id = i.id; end if;
  update public.orders set subtotal = (select coalesce(sum(price * qty), 0) from public.order_items where order_id = o.id) where id = o.id;
  perform public.refresh_pay_call(o.id);
  return i.qty - p_qty;
end $function$;
revoke all on function public.cancel_order_item(bigint, integer) from public;
grant execute on function public.cancel_order_item(bigint, integer) to authenticated;
revoke all on function public.cancel_order(bigint) from public;
grant execute on function public.cancel_order(bigint) to authenticated;
