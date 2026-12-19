-- 044: day-wise stock report (user: "kal closing ki thi, aaj ke orders mein kitna stock use hua woh dikhe").
-- Recipe deduction no longer stops at 0: if more is sold than the stock shows, the item goes below 0, so the
-- remaining amount always equals opening + bought - used (a minus means stock was not entered or counted).
create or replace function public.deduct_recipe_stock() returns trigger language plpgsql security definer set search_path to '' as $function$
declare r record; v_after numeric(12,4);
begin
  for r in
    select rc.stock_item_id, sum(rc.qty * (i->>'qty')::numeric) need
    from jsonb_array_elements(coalesce(new.items, '[]'::jsonb)) i
    join public.recipes rc on rc.menu_item_id = i->>'item_id'
    group by rc.stock_item_id
  loop
    update public.stock_items set qty = qty - r.need, updated_at = now() where id = r.stock_item_id returning qty into v_after;
    insert into public.stock_moves(stock_item_id, kind, change, qty_after, value, note, created_by)
    select r.stock_item_id, 'sale', -r.need, v_after, round(r.need * s.last_price, 2), 'Bill ' || new.table_no, 'Auto (recipe)' from public.stock_items s where s.id = r.stock_item_id;
  end loop;
  return new;
end $function$;

-- one row per stock item for a day (India time): opening (closing of the day before), bought, used by orders,
-- used by hand, wasted, count corrections, and what is left (now for today, end of day for an older day)
create or replace function public.stock_day(p_day date default null)
 returns table(id bigint, name_en text, name_hi text, unit text, opening numeric, bought numeric, sold numeric, used numeric, wasted numeric, adjusted numeric, left_qty numeric, counted boolean)
 language plpgsql stable security definer set search_path to ''
as $$
declare d date := coalesce(p_day, (now() at time zone 'Asia/Kolkata')::date); t0 timestamptz; t1 timestamptz; today boolean;
begin
  perform public.require_role(array['owner','manager']);
  t0 := d::timestamp at time zone 'Asia/Kolkata'; t1 := (d + 1)::timestamp at time zone 'Asia/Kolkata';
  today := d = (now() at time zone 'Asia/Kolkata')::date;
  return query
  select s.id, s.name_en, s.name_hi, s.unit,
    (select m.qty_after from public.stock_moves m where m.stock_item_id = s.id and m.created_at < t0 order by m.created_at desc, m.id desc limit 1),
    coalesce(sum(m.change) filter (where m.kind in ('purchase','void')), 0),
    coalesce(-sum(m.change) filter (where m.kind = 'sale'), 0),
    coalesce(-sum(m.change) filter (where m.kind = 'used'), 0),
    coalesce(-sum(m.change) filter (where m.kind = 'wastage'), 0),
    coalesce(sum(m.change) filter (where m.kind = 'count'), 0),
    case when today then s.qty else (select m2.qty_after from public.stock_moves m2 where m2.stock_item_id = s.id and m2.created_at < t1 order by m2.created_at desc, m2.id desc limit 1) end,
    bool_or(m.kind = 'count')
  from public.stock_items s left join public.stock_moves m on m.stock_item_id = s.id and m.created_at >= t0 and m.created_at < t1
  group by s.id order by 7 desc, s.name_en;
end $$;
revoke all on function public.stock_day(date) from public, anon;
grant execute on function public.stock_day(date) to authenticated;
