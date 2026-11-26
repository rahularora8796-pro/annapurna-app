-- 007: secure table QR codes, dish photos, kitchen sold-out, stricter role access,
--      offers checkbox removed (notice + owner opt-out), smart add-on suggestions.

-- ---------- 1. Secure QR per table ----------
alter table public.restaurant_tables add column if not exists qr_token text;
update public.restaurant_tables set qr_token = left(replace(gen_random_uuid()::text, '-', ''), 16) where qr_token is null;
alter table public.restaurant_tables alter column qr_token set not null;
alter table public.restaurant_tables alter column qr_token set default left(replace(gen_random_uuid()::text, '-', ''), 16);
create unique index if not exists restaurant_tables_qr_token_key on public.restaurant_tables(qr_token);

-- Tokens are secret: guests and staff can read table numbers, never tokens.
revoke select on public.restaurant_tables from anon, authenticated;
grant select (table_no, sort) on public.restaurant_tables to anon, authenticated;

-- token -> table number (guest pages call this once to show "Table 4")
create or replace function public.guest_table(p_token text) returns text
language plpgsql stable security definer set search_path = '' as $$
declare v text;
begin
  select table_no into v from public.restaurant_tables where qr_token = p_token;
  if v is null then raise exception 'Please scan the QR code on your table again'; end if;
  return v;
end $$;
revoke all on function public.guest_table(text) from public;
grant execute on function public.guest_table(text) to anon, authenticated;

-- Every guest function now receives the QR token in p_table and turns it into the table number.
do $$
declare f record; def text; head text; body text; pos int;
begin
  for f in select p.oid from pg_proc p join pg_namespace n on n.oid = p.pronamespace
           where n.nspname = 'public' and p.proname in ('place_order','guest_table_status','guest_call','guest_bill_preview','request_payment','submit_feedback')
  loop
    def := pg_get_functiondef(f.oid);
    if def like '%public.guest_table(p_table)%' then continue; end if;
    pos := strpos(def, 'AS $function$');
    head := left(def, pos - 1);
    body := substr(def, pos);
    body := regexp_replace(body, '\mp_table\M', 'public.guest_table(p_table)', 'g');
    execute head || body;
  end loop;
end $$;

-- Owner / manager: list tables with their QR tokens (for printing)
create or replace function public.table_qr_list() returns table(table_no text, qr_token text, sort int)
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public.require_role(array['owner','manager']);
  return query select t.table_no, t.qr_token, t.sort from public.restaurant_tables t order by t.sort;
end $$;

-- Owner: add a table
create or replace function public.add_table(p_no int) returns text
language plpgsql security definer set search_path = '' as $$
declare v text := 'T' || p_no;
begin
  perform public.require_role(array['owner']);
  if p_no not between 1 and 200 then raise exception 'Table number must be 1 to 200'; end if;
  insert into public.restaurant_tables(table_no, sort) values (v, p_no) on conflict (table_no) do nothing;
  return v;
end $$;

-- Owner: new QR code for a table (old printed QR stops working)
create or replace function public.rotate_table_qr(p_table text) returns text
language plpgsql security definer set search_path = '' as $$
declare v text := left(replace(gen_random_uuid()::text, '-', ''), 16);
begin
  perform public.require_role(array['owner']);
  update public.restaurant_tables set qr_token = v where table_no = p_table;
  if not found then raise exception 'Table not found'; end if;
  return v;
end $$;

-- ---------- 2. Dish photos ----------
alter table public.menu_items add column if not exists image_url text;
insert into storage.buckets(id, name, public, file_size_limit, allowed_mime_types)
values ('menu', 'menu', true, 2097152, array['image/webp','image/jpeg','image/png'])
on conflict (id) do nothing;
drop policy if exists "menu photos upload" on storage.objects;
drop policy if exists "menu photos update" on storage.objects;
drop policy if exists "menu photos delete" on storage.objects;
create policy "menu photos upload" on storage.objects for insert to authenticated
  with check (bucket_id = 'menu' and (select public.my_role()) in ('owner','manager'));
create policy "menu photos update" on storage.objects for update to authenticated
  using (bucket_id = 'menu' and (select public.my_role()) in ('owner','manager'));
create policy "menu photos delete" on storage.objects for delete to authenticated
  using (bucket_id = 'menu' and (select public.my_role()) in ('owner','manager'));

-- ---------- 3. Kitchen can mark dishes sold out ----------
create or replace function public.set_item_available(p_id text, p_available boolean) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.require_role(array['owner','manager','kitchen']);
  update public.menu_items set available = p_available where id = p_id;
end $$;

-- ---------- 4. Stricter role access ----------
-- Customer list (names, numbers, spend) and settings: owner only. Sales: owner + manager.
drop policy if exists "owner sees customers" on public.customers;
create policy "owner sees customers" on public.customers for select to authenticated
  using ((select public.my_role()) = 'owner');
create policy "owner updates customers" on public.customers for update to authenticated
  using ((select public.my_role()) = 'owner') with check ((select public.my_role()) = 'owner');
drop policy if exists "owner edits settings" on public.settings;
create policy "owner edits settings" on public.settings for update to authenticated
  using ((select public.my_role()) = 'owner') with check ((select public.my_role()) = 'owner');
drop policy if exists "staff see payments" on public.payments;
create policy "managers see payments" on public.payments for select to authenticated
  using ((select public.my_role()) in ('owner','manager'));
drop policy if exists "owner sees redemptions" on public.offer_redemptions;
create policy "owner sees redemptions" on public.offer_redemptions for select to authenticated
  using ((select public.my_role()) in ('owner','manager'));

-- ---------- 5. Offers checkbox removed ----------
-- Guests see a notice instead; every customer can get offers unless the owner marks them opted out.
-- An opt-out set by the owner is never switched back on by a later order.
create or replace function public.upsert_customer(p_name text, p_phone text, p_offers boolean, p_bday_day integer, p_bday_month integer, p_source text, p_campaign text)
returns uuid language plpgsql security definer set search_path = '' as $$
declare v_id uuid; v_name text := trim(coalesce(p_name, '')); v_phone text := regexp_replace(coalesce(p_phone, ''), '\D', '', 'g');
begin
  if char_length(v_name) not between 2 and 60 then raise exception 'Please enter your name'; end if;
  if v_phone !~ '^[6-9][0-9]{9}$' then raise exception 'Please enter a valid 10-digit mobile number'; end if;
  if p_bday_day is not null and (p_bday_day not between 1 and 31 or p_bday_month is null or p_bday_month not between 1 and 12) then p_bday_day := null; p_bday_month := null; end if;
  insert into public.customers(phone, name, offers_ok, consent_at, birthday_day, birthday_month, first_source, first_campaign)
  values (v_phone, v_name, true, now(), p_bday_day, p_bday_month, left(nullif(p_source, ''), 60), left(nullif(p_campaign, ''), 100))
  on conflict (phone) do update set name = excluded.name,
     birthday_day = coalesce(excluded.birthday_day, public.customers.birthday_day),
     birthday_month = coalesce(excluded.birthday_month, public.customers.birthday_month),
     first_source = coalesce(public.customers.first_source, excluded.first_source),
     first_campaign = coalesce(public.customers.first_campaign, excluded.first_campaign)
  returning id into v_id;
  return v_id;
end $$;
revoke all on function public.upsert_customer(text,text,boolean,integer,integer,text,text) from public, anon, authenticated;
alter table public.customers alter column offers_ok set default true;
update public.customers set offers_ok = true, consent_at = coalesce(consent_at, now()) where offers_ok = false;

-- ---------- 6. Smart add-on suggestions ----------
-- For each dish, the dishes most often ordered with it in the last 90 days (no personal data).
create or replace function public.popular_pairs() returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_object_agg(item_id, picks), '{}'::jsonb) from (
    select a_item as item_id, jsonb_agg(b_item order by n desc) filter (where rk <= 3) as picks from (
      select a.item_id a_item, b.item_id b_item, count(*) n,
             row_number() over (partition by a.item_id order by count(*) desc) rk
      from public.order_items a join public.order_items b on a.order_id = b.order_id and a.item_id <> b.item_id
      join public.orders o on o.id = a.order_id
      where o.created_at > now() - interval '90 days' and o.status <> 'cancelled'
      group by a.item_id, b.item_id) x
    group by a_item) y where picks is not null
$$;

-- ---------- grants ----------
revoke all on function public.table_qr_list(), public.add_table(int), public.rotate_table_qr(text), public.set_item_available(text, boolean) from public, anon;
grant execute on function public.table_qr_list(), public.add_table(int), public.rotate_table_qr(text), public.set_item_available(text, boolean) to authenticated;
revoke all on function public.popular_pairs() from public;
grant execute on function public.popular_pairs() to anon, authenticated;
