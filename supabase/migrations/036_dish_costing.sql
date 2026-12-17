-- 036: costing per dish for the owner: cost from ingredients that have a rate, and how many ingredients still have no rate
-- (so a dish never shows a false ₹0 cost while rates are missing).
create or replace function public.dish_costing()
 returns table(menu_item_id text, cost numeric, missing integer, lines integer)
 language plpgsql stable security definer set search_path to ''
as $function$
begin
  perform public.require_role(array['owner']);
  return query
    select r.menu_item_id, round(sum(case when s.last_price > 0 then r.qty * s.last_price else 0 end), 2),
           (count(*) filter (where coalesce(s.last_price, 0) <= 0))::int, count(*)::int
    from public.recipes r join public.stock_items s on s.id = r.stock_item_id
    group by r.menu_item_id;
end $function$;
revoke all on function public.dish_costing() from public;
grant execute on function public.dish_costing() to authenticated;
