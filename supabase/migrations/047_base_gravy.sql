-- 047: prepared items (base gravy). A prepared item has its own batch recipe (prep_recipes, per 1 unit of output).
-- make_prep(item, qty): "5 kg gravy bani" → takes the raw items off stock, adds the gravy, and sets the gravy's
-- cost per kg from the raw items. Dishes then take gravy off stock with every bill, like any other item.
create table if not exists public.prep_recipes (
  output_id bigint not null references public.stock_items(id) on delete cascade,
  input_id bigint not null references public.stock_items(id),
  qty numeric(12,4) not null check (qty > 0),
  primary key (output_id, input_id));
create index if not exists prep_recipes_input_idx on public.prep_recipes(input_id);
alter table public.prep_recipes enable row level security;
drop policy if exists "staff see prep recipes" on public.prep_recipes;
create policy "staff see prep recipes" on public.prep_recipes for select to authenticated using ((select public.is_staff()));

alter table public.stock_moves drop constraint if exists stock_moves_kind_check;
alter table public.stock_moves add constraint stock_moves_kind_check check (kind = any (array['purchase','used','wastage','count','void','sale','prep']));

create or replace function public.make_prep(p_item bigint, p_qty numeric)
 returns numeric language plpgsql security definer set search_path to ''
as $$
declare r record; v_after numeric(12,4); v_cost numeric(12,2) := 0; v_who text := public.actor_name(); v_name text;
begin
  perform public.require_role(array['owner','manager','kitchen']);
  if p_qty is null or p_qty <= 0 or p_qty > 200 then raise exception 'Check the quantity'; end if;
  select name_en into v_name from public.stock_items where id = p_item;
  if not exists(select 1 from public.prep_recipes where output_id = p_item) then raise exception 'This item has no batch recipe'; end if;
  for r in select pr.input_id, pr.qty * p_qty need, s.last_price from public.prep_recipes pr join public.stock_items s on s.id = pr.input_id where pr.output_id = p_item loop
    update public.stock_items set qty = qty - r.need, updated_at = now() where id = r.input_id returning qty into v_after;
    insert into public.stock_moves(stock_item_id, kind, change, qty_after, value, note, created_by)
    values (r.input_id, 'prep', -r.need, v_after, round(r.need * coalesce(r.last_price, 0), 2), 'For ' || v_name || ' ' || trim_scale(p_qty), v_who);
    v_cost := v_cost + r.need * coalesce(r.last_price, 0);
  end loop;
  update public.stock_items set qty = qty + p_qty, updated_at = now(), last_price = case when v_cost > 0 then round(v_cost / p_qty, 2) else last_price end
   where id = p_item returning qty into v_after;
  insert into public.stock_moves(stock_item_id, kind, change, qty_after, value, note, created_by)
  values (p_item, 'prep', p_qty, v_after, round(v_cost, 2), 'Batch made', v_who);
  return v_after;
end $$;
revoke all on function public.make_prep(bigint, numeric) from public, anon;
grant execute on function public.make_prep(bigint, numeric) to authenticated;

-- day report: a batch made counts as "came in" for the gravy and "used by hand" for its raw items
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
    coalesce(sum(m.change) filter (where m.kind in ('purchase','void') or (m.kind = 'prep' and m.change > 0)), 0),
    coalesce(-sum(m.change) filter (where m.kind = 'sale'), 0),
    coalesce(-sum(m.change) filter (where m.kind = 'used' or (m.kind = 'prep' and m.change < 0)), 0),
    coalesce(-sum(m.change) filter (where m.kind = 'wastage'), 0),
    coalesce(sum(m.change) filter (where m.kind = 'count'), 0),
    case when today then s.qty else (select m2.qty_after from public.stock_moves m2 where m2.stock_item_id = s.id and m2.created_at < t1 order by m2.created_at desc, m2.id desc limit 1) end,
    bool_or(m.kind = 'count')
  from public.stock_items s left join public.stock_moves m on m.stock_item_id = s.id and m.created_at >= t0 and m.created_at < t1
  group by s.id order by 7 desc, s.name_en;
end $$;

-- the app reads batch recipes with the owner/manager data
create or replace function public.prep_list()
 returns jsonb language sql stable security definer set search_path to ''
as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', o.id, 'name_en', o.name_en, 'name_hi', o.name_hi, 'unit', o.unit, 'qty', o.qty,
    'last_made', (select max(created_at) from public.stock_moves m where m.stock_item_id = o.id and m.kind = 'prep' and m.change > 0),
    'per_day', (select round(coalesce(sum(-m.change), 0) / 3, 3) from public.stock_moves m where m.stock_item_id = o.id and m.kind = 'sale' and m.created_at > now() - interval '3 days'),
    'items', (select jsonb_agg(jsonb_build_object('name_en', s.name_en, 'name_hi', s.name_hi, 'unit', s.unit, 'qty', pr.qty) order by pr.qty desc)
              from public.prep_recipes pr join public.stock_items s on s.id = pr.input_id where pr.output_id = o.id))), '[]'::jsonb)
  from public.stock_items o where exists(select 1 from public.prep_recipes p where p.output_id = o.id) and public.is_staff();
$$;
revoke all on function public.prep_list() from public, anon;
grant execute on function public.prep_list() to authenticated;
-- 047 data: universal base gravy. Gravy dishes now take 'Base gravy' + their own extras; onion, tomato, ginger-garlic and dry masala come from the gravy batch.
insert into public.stock_items(name_en,name_hi,unit,qty,low_at,last_price) select 'Base gravy (all-purpose)','बेस ग्रेवी (सब सब्ज़ियों की)','kg',0,0.5,0 where not exists(select 1 from public.stock_items where name_en='Base gravy (all-purpose)');
delete from public.prep_recipes where output_id=(select id from public.stock_items where name_en='Base gravy (all-purpose)');
insert into public.prep_recipes(output_id,input_id,qty) values ((select id from public.stock_items where name_en='Base gravy (all-purpose)'),(select id from public.stock_items where name_en='Onion'),0.4);
insert into public.prep_recipes(output_id,input_id,qty) values ((select id from public.stock_items where name_en='Base gravy (all-purpose)'),(select id from public.stock_items where name_en='Tomato'),0.5);
insert into public.prep_recipes(output_id,input_id,qty) values ((select id from public.stock_items where name_en='Base gravy (all-purpose)'),(select id from public.stock_items where name_en='Refined oil'),0.06);
insert into public.prep_recipes(output_id,input_id,qty) values ((select id from public.stock_items where name_en='Base gravy (all-purpose)'),(select id from public.stock_items where name_en='Kaju (cashew)'),0.025);
insert into public.prep_recipes(output_id,input_id,qty) values ((select id from public.stock_items where name_en='Base gravy (all-purpose)'),(select id from public.stock_items where name_en='Garlic'),0.02);
insert into public.prep_recipes(output_id,input_id,qty) values ((select id from public.stock_items where name_en='Base gravy (all-purpose)'),(select id from public.stock_items where name_en='Ginger'),0.02);
insert into public.prep_recipes(output_id,input_id,qty) values ((select id from public.stock_items where name_en='Base gravy (all-purpose)'),(select id from public.stock_items where name_en='Green chilli'),0.008);
insert into public.prep_recipes(output_id,input_id,qty) values ((select id from public.stock_items where name_en='Base gravy (all-purpose)'),(select id from public.stock_items where name_en='Salt'),0.014);
insert into public.prep_recipes(output_id,input_id,qty) values ((select id from public.stock_items where name_en='Base gravy (all-purpose)'),(select id from public.stock_items where name_en='Red chilli powder'),0.01);
insert into public.prep_recipes(output_id,input_id,qty) values ((select id from public.stock_items where name_en='Base gravy (all-purpose)'),(select id from public.stock_items where name_en='Dhaniya powder'),0.01);
insert into public.prep_recipes(output_id,input_id,qty) values ((select id from public.stock_items where name_en='Base gravy (all-purpose)'),(select id from public.stock_items where name_en='Haldi (turmeric)'),0.004);
insert into public.prep_recipes(output_id,input_id,qty) values ((select id from public.stock_items where name_en='Base gravy (all-purpose)'),(select id from public.stock_items where name_en='Jeera (cumin)'),0.004);
insert into public.prep_recipes(output_id,input_id,qty) values ((select id from public.stock_items where name_en='Base gravy (all-purpose)'),(select id from public.stock_items where name_en='Garam masala'),0.005);
delete from public.recipes where menu_item_id='paneer0';
insert into public.recipes(menu_item_id,stock_item_id,qty) values ('paneer0',95,0.1),('paneer0',129,0.06),('paneer0',142,0.0068),('paneer0',98,0.01),('paneer0',139,0.004),('paneer0',138,0.0012),('paneer0',152,0.0007),('paneer0',(select id from public.stock_items where name_en='Base gravy (all-purpose)'),0.22);
delete from public.recipes where menu_item_id='paneer1';
insert into public.recipes(menu_item_id,stock_item_id,qty) values ('paneer1',132,0.25),('paneer1',95,0.1),('paneer1',142,0.009),('paneer1',98,0.015),('paneer1',96,0.01),('paneer1',137,0.006),('paneer1',143,0.0026),('paneer1',138,0.0022),('paneer1',136,0.001),('paneer1',(select id from public.stock_items where name_en='Base gravy (all-purpose)'),0.1);
delete from public.recipes where menu_item_id='paneer2';
insert into public.recipes(menu_item_id,stock_item_id,qty) values ('paneer2',95,0.12),('paneer2',124,0.03),('paneer2',142,0.0062),('paneer2',98,0.015),('paneer2',96,0.01),('paneer2',139,0.004),('paneer2',138,0.0012),('paneer2',152,0.0007),('paneer2',(select id from public.stock_items where name_en='Base gravy (all-purpose)'),0.23);
delete from public.recipes where menu_item_id='paneer3';
insert into public.recipes(menu_item_id,stock_item_id,qty) values ('paneer3',95,0.12),('paneer3',124,0.07),('paneer3',142,0.0106),('paneer3',139,0.004),('paneer3',150,0.0011),('paneer3',138,0.0011),('paneer3',152,0.0007),('paneer3',(select id from public.stock_items where name_en='Base gravy (all-purpose)'),0.24);
delete from public.recipes where menu_item_id='paneer4';
insert into public.recipes(menu_item_id,stock_item_id,qty) values ('paneer4',123,0.04),('paneer4',95,0.12),('paneer4',98,0.035),('paneer4',96,0.025),('paneer4',159,0.0065),('paneer4',144,0.006),('paneer4',139,0.003),('paneer4',138,0.0012),('paneer4',152,0.001),('paneer4',(select id from public.stock_items where name_en='Base gravy (all-purpose)'),0.22);
delete from public.recipes where menu_item_id='paneer5';
insert into public.recipes(menu_item_id,stock_item_id,qty) values ('paneer5',95,0.12),('paneer5',98,0.04),('paneer5',94,0.03),('paneer5',159,0.017),('paneer5',96,0.015),('paneer5',142,0.0028),('paneer5',144,0.005),('paneer5',137,0.0026),('paneer5',143,0.0023),('paneer5',136,0.0016),('paneer5',138,0.002),('paneer5',152,0.001),('paneer5',(select id from public.stock_items where name_en='Base gravy (all-purpose)'),0.12);
delete from public.recipes where menu_item_id='paneer6';
insert into public.recipes(menu_item_id,stock_item_id,qty) values ('paneer6',95,0.12),('paneer6',94,0.03),('paneer6',124,0.03),('paneer6',142,0.0056),('paneer6',98,0.02),('paneer6',96,0.015),('paneer6',139,0.004),('paneer6',138,0.0011),('paneer6',152,0.0007),('paneer6',(select id from public.stock_items where name_en='Base gravy (all-purpose)'),0.24);
delete from public.recipes where menu_item_id='paneer8';
insert into public.recipes(menu_item_id,stock_item_id,qty) values ('paneer8',95,0.12),('paneer8',98,0.03),('paneer8',96,0.02),('paneer8',159,0.0055),('paneer8',144,0.006),('paneer8',139,0.003),('paneer8',152,0.001),('paneer8',(select id from public.stock_items where name_en='Base gravy (all-purpose)'),0.26);
delete from public.recipes where menu_item_id='paneer9';
insert into public.recipes(menu_item_id,stock_item_id,qty) values ('paneer9',95,0.1),('paneer9',159,0.035),('paneer9',98,0.03),('paneer9',96,0.02),('paneer9',142,0.006),('paneer9',139,0.0036),('paneer9',138,0.0011),('paneer9',152,0.0006),('paneer9',(select id from public.stock_items where name_en='Base gravy (all-purpose)'),0.2);
delete from public.recipes where menu_item_id='sabzi1';
insert into public.recipes(menu_item_id,stock_item_id,qty) values ('sabzi1',121,0.2),('sabzi1',123,0.035),('sabzi1',142,0.0098),('sabzi1',137,0.0016),('sabzi1',143,0.0016),('sabzi1',139,0.004),('sabzi1',138,0.0016),('sabzi1',(select id from public.stock_items where name_en='Base gravy (all-purpose)'),0.17);
delete from public.recipes where menu_item_id='sabzi2';
insert into public.recipes(menu_item_id,stock_item_id,qty) values ('sabzi2',123,0.06),('sabzi2',110,0.06),('sabzi2',142,0.0032),('sabzi2',139,0.004),('sabzi2',144,0.003),('sabzi2',(select id from public.stock_items where name_en='Base gravy (all-purpose)'),0.28);
delete from public.recipes where menu_item_id='sabzi3';
insert into public.recipes(menu_item_id,stock_item_id,qty) values ('sabzi3',110,0.07),('sabzi3',94,0.03),('sabzi3',142,0.0106),('sabzi3',139,0.004),('sabzi3',138,0.0011),('sabzi3',152,0.0007),('sabzi3',(select id from public.stock_items where name_en='Base gravy (all-purpose)'),0.24);
delete from public.recipes where menu_item_id='sabzi4';
insert into public.recipes(menu_item_id,stock_item_id,qty) values ('sabzi4',128,0.06),('sabzi4',121,0.05),('sabzi4',127,0.04),('sabzi4',124,0.04),('sabzi4',126,0.04),('sabzi4',129,0.03),('sabzi4',142,0.0052),('sabzi4',98,0.01),('sabzi4',96,0.01),('sabzi4',139,0.0032),('sabzi4',152,0.0006),('sabzi4',(select id from public.stock_items where name_en='Base gravy (all-purpose)'),0.18);
delete from public.recipes where menu_item_id='sabzi5';
insert into public.recipes(menu_item_id,stock_item_id,qty) values ('sabzi5',128,0.06),('sabzi5',121,0.05),('sabzi5',127,0.04),('sabzi5',124,0.04),('sabzi5',126,0.04),('sabzi5',95,0.03),('sabzi5',129,0.03),('sabzi5',98,0.02),('sabzi5',142,0.006),('sabzi5',96,0.015),('sabzi5',159,0.003),('sabzi5',139,0.0036),('sabzi5',138,0.0011),('sabzi5',152,0.0006),('sabzi5',(select id from public.stock_items where name_en='Base gravy (all-purpose)'),0.2);
delete from public.recipes where menu_item_id='sabzi6';
insert into public.recipes(menu_item_id,stock_item_id,qty) values ('sabzi6',121,0.06),('sabzi6',95,0.06),('sabzi6',98,0.04),('sabzi6',142,0.0292),('sabzi6',159,0.0185),('sabzi6',96,0.015),('sabzi6',102,0.01),('sabzi6',137,0.0014),('sabzi6',144,0.005),('sabzi6',143,0.0015),('sabzi6',138,0.0016),('sabzi6',152,0.001),('sabzi6',(select id from public.stock_items where name_en='Base gravy (all-purpose)'),0.18);
delete from public.recipes where menu_item_id='sabzi7';
insert into public.recipes(menu_item_id,stock_item_id,qty) values ('sabzi7',159,0.065),('sabzi7',98,0.03),('sabzi7',96,0.02),('sabzi7',142,0.006),('sabzi7',139,0.0036),('sabzi7',138,0.0011),('sabzi7',152,0.0006),('sabzi7',(select id from public.stock_items where name_en='Base gravy (all-purpose)'),0.2);
delete from public.recipes where menu_item_id='dal0';
insert into public.recipes(menu_item_id,stock_item_id,qty) values ('dal0',105,0.075),('dal0',142,0.006),('dal0',99,0.005),('dal0',137,0.003),('dal0',136,0.002),('dal0',138,0.0022),('dal0',139,0.003),('dal0',147,0.0016),('dal0',152,0.0005),('dal0',(select id from public.stock_items where name_en='Base gravy (all-purpose)'),0.1);
delete from public.recipes where menu_item_id='dal1';
insert into public.recipes(menu_item_id,stock_item_id,qty) values ('dal1',105,0.04),('dal1',106,0.035),('dal1',99,0.015),('dal1',137,0.0074),('dal1',136,0.0024),('dal1',138,0.0024),('dal1',139,0.003),('dal1',143,0.0017),('dal1',147,0.0017),('dal1',(select id from public.stock_items where name_en='Base gravy (all-purpose)'),0.08);
delete from public.recipes where menu_item_id='thali0';
insert into public.recipes(menu_item_id,stock_item_id,qty) values ('thali0',101,0.175),('thali0',133,0.13),('thali0',103,0.06),('thali0',105,0.0375),('thali0',96,0.02),('thali0',142,0.01),('thali0',139,0.0035),('thali0',143,0.0018),('thali0',99,0.0025),('thali0',147,0.0016),('thali0',152,0.0003),('thali0',(select id from public.stock_items where name_en='Base gravy (all-purpose)'),0.1);
delete from public.recipes where menu_item_id='thali1';
insert into public.recipes(menu_item_id,stock_item_id,qty) values ('thali1',112,1.0),('thali1',101,0.175),('thali1',133,0.13),('thali1',94,0.08),('thali1',103,0.06),('thali1',95,0.06),('thali1',105,0.0375),('thali1',142,0.0134),('thali1',96,0.025),('thali1',113,0.008),('thali1',98,0.008),('thali1',143,0.0033),('thali1',139,0.0055),('thali1',138,0.0013),('thali1',147,0.0017),('thali1',99,0.0025),('thali1',152,0.0006),('thali1',(select id from public.stock_items where name_en='Base gravy (all-purpose)'),0.21);
delete from public.recipes where menu_item_id='thali2';
insert into public.recipes(menu_item_id,stock_item_id,qty) values ('thali2',103,0.1),('thali2',105,0.0525),('thali2',142,0.0042),('thali2',99,0.0035),('thali2',137,0.0021),('thali2',136,0.0014),('thali2',138,0.0015),('thali2',139,0.0021),('thali2',147,0.0011),('thali2',152,0.0003),('thali2',(select id from public.stock_items where name_en='Base gravy (all-purpose)'),0.07);
delete from public.recipes where menu_item_id='thali3';
insert into public.recipes(menu_item_id,stock_item_id,qty) values ('thali3',101,0.14),('thali3',95,0.07),('thali3',142,0.0042),('thali3',98,0.01),('thali3',96,0.005),('thali3',139,0.0024),('thali3',152,0.0004),('thali3',(select id from public.stock_items where name_en='Base gravy (all-purpose)'),0.13);
