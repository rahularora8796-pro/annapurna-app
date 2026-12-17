-- 035a (applied before 035): recipes and stock moves keep 0.1 g / 0.1 ml (4 decimals in kg / L), so small spice amounts are not lost
alter table public.recipes alter column qty type numeric(12,4);
alter table public.stock_moves alter column change type numeric(12,4), alter column qty_after type numeric(12,4);
do $$ declare d text := pg_get_functiondef('public.deduct_recipe_stock()'::regprocedure); begin
  if position('v_after numeric(12,3)' in d) = 0 then raise exception 'deduct_recipe_stock changed'; end if;
  execute replace(d, 'v_after numeric(12,3)', 'v_after numeric(12,4)');
end $$;
