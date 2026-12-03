-- 018: audit fixes (3 Dec 2026)
-- 1. Orders can only contain dishes that are on the live menu (not removed, section not hidden).
-- 2. Online UPI orders are refused while no UPI ID is set (customer would have no way to pay).
-- 3. Distance message rounded ("7.5 km", "3 km").
-- 4. Indexes for foreign keys flagged by the advisor.
do $mig$
declare src text; n int;
begin
  -- place_order
  select pg_get_functiondef('public.place_order(text,jsonb,text,text,boolean,integer,integer,text,text)'::regprocedure) into src;
  n := length(src);
  src := replace(src, 'select * into m from public.menu_items where id = r.item_id and available;',
    'select mi.* into m from public.menu_items mi where mi.id = r.item_id and mi.available and not mi.archived and exists(select 1 from public.categories c where c.id = mi.category_id and not c.archived);');
  if length(src) = n then raise exception 'place_order pattern not found'; end if;
  execute src;

  -- place_online_order
  select pg_get_functiondef('public.place_online_order(text,jsonb,text,text,numeric,numeric,text,text,text,text,integer,integer,text,text)'::regprocedure) into src;
  n := length(src);
  src := replace(src, 'select * into m from public.menu_items where id = r.item_id and available;',
    'select mi.* into m from public.menu_items mi where mi.id = r.item_id and mi.available and not mi.archived and exists(select 1 from public.categories c where c.id = mi.category_id and not c.archived);');
  if length(src) = n then raise exception 'place_online_order item pattern not found'; end if;
  n := length(src);
  src := replace(src, 'You can choose takeaway instead.'', v_km, s.delivery_radius_km;',
    'You can choose takeaway instead.'', trim_scale(round(v_km, 1)), trim_scale(s.delivery_radius_km::numeric);');
  if length(src) = n then raise exception 'place_online_order distance pattern not found'; end if;
  n := length(src);
  src := replace(src, 'if p_pay not in (''upi'',''cod'') then raise exception ''Choose how you will pay''; end if;',
    'if p_pay not in (''upi'',''cod'') then raise exception ''Choose how you will pay''; end if;
  if p_pay = ''upi'' and nullif(trim(coalesce(s.upi_id, '''')), '''') is null then raise exception ''Online payment is not set up yet. Please choose cash or call us.''; end if;');
  if length(src) = n then raise exception 'place_online_order pay pattern not found'; end if;
  execute src;
end $mig$;

create index if not exists online_order_items_item_idx on public.online_order_items(item_id);
create index if not exists online_orders_customer_idx on public.online_orders(customer_id);
create index if not exists orders_online_idx on public.orders(online_id);
create index if not exists purchase_items_stock_idx on public.purchase_items(stock_item_id);
create index if not exists push_subs_customer_idx on public.push_subs(customer_id);
create index if not exists recipes_stock_idx on public.recipes(stock_item_id);
create index if not exists salary_payments_expense_idx on public.salary_payments(expense_id);
create index if not exists salary_payments_user_idx on public.salary_payments(user_id);
create index if not exists staff_invites_target_idx on public.staff_invites(target_user);
create index if not exists stock_moves_purchase_idx on public.stock_moves(purchase_id);
create index if not exists supplier_payments_purchase_idx on public.supplier_payments(purchase_id);
