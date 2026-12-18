-- 039: bulk orders: up to 200 of one item (was 20) and up to 60 different items in one order (was 30)
alter table public.order_items drop constraint if exists order_items_qty_check;
alter table public.order_items add constraint order_items_qty_check check (qty >= 1 and qty <= 200);
alter table public.online_order_items drop constraint if exists online_order_items_qty_check;
alter table public.online_order_items add constraint online_order_items_qty_check check (qty >= 1 and qty <= 200);
do $$ declare f text; d text; begin
  foreach f in array array['place_order','place_online_order'] loop
    select pg_get_functiondef(p.oid) into d from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = f;
    if position('r.qty > 20 then' in d) = 0 or position('not between 1 and 30 then' in d) = 0 then raise exception '% changed', f; end if;
    execute replace(replace(d, 'r.qty > 20 then', 'r.qty > 200 then'), 'not between 1 and 30 then', 'not between 1 and 60 then');
  end loop;
end $$;
