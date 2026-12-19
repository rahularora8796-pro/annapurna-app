-- 046: an order paid before it was cooked vanished from the kitchen / waiter / manager phones, because row-level
-- security let only the owner see paid orders (040 kept it in the kitchen on the server, but the phones could not read it).
-- Now all staff also see paid orders that are still being made or waiting to be served (last 24 h) and their items.
drop policy if exists "staff see orders" on public.orders;
create policy "staff see orders" on public.orders for select to authenticated using (
  (select public.is_staff()) and (
    (select public.my_role()) = 'owner' or not paid
    or (status in ('new','cooking','ready') and created_at > now() - interval '1 day')));

drop policy if exists "staff see order items" on public.order_items;
create policy "staff see order items" on public.order_items for select to authenticated using (
  (select public.is_staff()) and (
    (select public.my_role()) = 'owner'
    or exists(select 1 from public.orders o where o.id = order_items.order_id
              and (not o.paid or (o.status in ('new','cooking','ready') and o.created_at > now() - interval '1 day')))));

-- 19 Dec: three afternoon orders (paid 1:28, 3:24, 4:30 pm) were hidden from the kitchen and never marked; the
-- customers were served and left long ago, so they are closed here instead of popping up in the kitchen now.
update public.order_items set done = true, ready_at = coalesce(ready_at, now()) where order_id in (232, 247, 253) and not done;
update public.orders set status = 'served' where id in (232, 247, 253) and paid and status in ('new','cooking','ready');
-- and order 220 (T8, 10:59 am, 2 Mathri, paid) the same way
update public.order_items set done = true, ready_at = coalesce(ready_at, now()) where order_id = 220 and not done;
update public.orders set status = 'served' where id = 220 and paid and status in ('new','cooking','ready');
