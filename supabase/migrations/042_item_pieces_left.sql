-- 042: limited pieces for a dish (e.g. "Mathri: only 10 pieces today").
-- menu_items.stock_left: null = no limit; a number = how many can still be sold. Every order (table or online)
-- takes from it; at 0 the dish goes out of stock by itself. A cancelled order / removed item / rejected online
-- order gives the pieces back.
alter table public.menu_items add column if not exists stock_left integer;
alter table public.menu_items drop constraint if exists menu_items_stock_left_check;
alter table public.menu_items add constraint menu_items_stock_left_check check (stock_left is null or stock_left between 0 and 9999);

create or replace function public.item_stock_take() returns trigger language plpgsql security definer set search_path to '' as $$
declare v int; n text;
begin
  select stock_left, name_en into v, n from public.menu_items where id = new.item_id for update;
  if v is null then return new; end if;
  if new.qty > v then
    if v = 0 then raise exception 'Sorry, an item just sold out. Please refresh the menu.'; end if;
    raise exception 'Only % left: %', v, n;
  end if;
  update public.menu_items set stock_left = v - new.qty, available = case when v - new.qty = 0 then false else available end where id = new.item_id;
  return new;
end $$;

create or replace function public.item_stock_give(p_item text, p_qty int) returns void language plpgsql security definer set search_path to '' as $$
begin
  if p_qty > 0 then
    update public.menu_items set stock_left = stock_left + p_qty, available = available or stock_left = 0 where id = p_item and stock_left is not null;
  end if;
end $$;
revoke all on function public.item_stock_give(text, int) from public, anon, authenticated;

create or replace function public.item_stock_back() returns trigger language plpgsql security definer set search_path to '' as $$
begin
  if tg_op = 'DELETE' then
    if not exists(select 1 from public.orders o where o.id = old.order_id and o.status = 'cancelled') then perform public.item_stock_give(old.item_id, old.qty); end if;
    return old;
  end if;
  if new.qty < old.qty then perform public.item_stock_give(new.item_id, old.qty - new.qty); end if;
  return new;
end $$;

create or replace function public.order_stock_back() returns trigger language plpgsql security definer set search_path to '' as $$
declare r record;
begin
  if tg_table_name = 'orders' then
    for r in select item_id, sum(qty)::int q from public.order_items where order_id = new.id group by 1 loop perform public.item_stock_give(r.item_id, r.q); end loop;
  else
    for r in select item_id, sum(qty)::int q from public.online_order_items where online_id = new.id group by 1 loop perform public.item_stock_give(r.item_id, r.q); end loop;
  end if;
  return new;
end $$;

drop trigger if exists order_items_stock_take on public.order_items;
create trigger order_items_stock_take before insert on public.order_items for each row execute function public.item_stock_take();
drop trigger if exists online_items_stock_take on public.online_order_items;
create trigger online_items_stock_take before insert on public.online_order_items for each row execute function public.item_stock_take();
drop trigger if exists order_items_stock_back on public.order_items;
create trigger order_items_stock_back after delete or update of qty on public.order_items for each row execute function public.item_stock_back();
drop trigger if exists orders_stock_back on public.orders;
create trigger orders_stock_back after update of status on public.orders for each row
  when (new.status = 'cancelled' and old.status is distinct from 'cancelled') execute function public.order_stock_back();
drop trigger if exists online_orders_stock_back on public.online_orders;
create trigger online_orders_stock_back after update of status on public.online_orders for each row
  when (new.status = 'rejected' and old.status is distinct from 'rejected') execute function public.order_stock_back();

revoke all on function public.item_stock_take() from public, anon, authenticated;
revoke all on function public.item_stock_back() from public, anon, authenticated;
revoke all on function public.order_stock_back() from public, anon, authenticated;

-- 19 Dec: Rajasthani Mathri, 10 pieces
update public.menu_items set stock_left = 10, available = true where id = 'chai5';
