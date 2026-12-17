-- 033: "Pack karke dena" — a customer can ask for an order (its items) to be packed. Each item carries pack.
alter table public.order_items add column if not exists pack boolean not null default false;

do $$ declare d text := pg_get_functiondef('public.place_order(text,jsonb,text,text,boolean,integer,integer,text,text)'::regprocedure);
  r text[][] := array[
    array['as x(item_id text, qty int, jain boolean, deal_from text)', 'as x(item_id text, qty int, jain boolean, deal_from text, pack boolean)'],
    array['is_deal, station, pass)', 'is_deal, station, pass, pack)'],
    array['m.station, true) returning id into v_item', 'm.station, true, coalesce(r.pack, false)) returning id into v_item'],
    array['is_deal, station)', 'is_deal, station, pack)'],
    array['v_deal, m.station);', 'v_deal, m.station, coalesce(r.pack, false));']];
  i int;
begin
  for i in 1..array_length(r, 1) loop
    if (length(d) - length(replace(d, r[i][1], ''))) / length(r[i][1]) <> 1 then raise exception 'place_order: expected one "%"', r[i][1]; end if;
    d := replace(d, r[i][1], r[i][2]);
  end loop;
  execute d;
  d := pg_get_functiondef('public.guest_table_status(text,text)'::regprocedure);
  if position('''pass'', i.pass)' in d) = 0 then raise exception 'guest_table_status changed'; end if;
  execute replace(d, '''pass'', i.pass)', '''pass'', i.pass, ''pack'', i.pack)');
end $$;
