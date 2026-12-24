-- 052: reviews like Google: overall stars + Food / Service / Atmosphere stars, a Post button,
-- and the reviews shown publicly on the review page (first name + initial only, never the number).

alter table public.reviews add column if not exists food smallint check (food between 1 and 5);
alter table public.reviews add column if not exists service smallint check (service between 1 and 5);
alter table public.reviews add column if not exists ambience smallint check (ambience between 1 and 5);

-- "Dheeraj Patidar" -> "Dheeraj P."
create or replace function public.review_display_name(n text) returns text language sql immutable as $$
  select case when coalesce(trim(n), '') = '' then 'Customer'
    else initcap(split_part(trim(n), ' ', 1)) ||
      case when split_part(trim(n), ' ', 2) <> '' then ' ' || upper(left(split_part(trim(n), ' ', 2), 1)) || '.' else '' end end
$$;

create or replace function public.review_get(p_token text) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'no', 'ANP-' || to_char(p.created_at at time zone 'Asia/Kolkata', 'YYMM') || '-' || lpad(p.id::text, 5, '0'),
    'name', split_part(coalesce(c.name, ''), ' ', 1),
    'display', public.review_display_name(c.name),
    'rating', r.rating, 'comment', r.comment, 'food', r.food, 'service', r.service, 'ambience', r.ambience,
    'at', coalesce(r.updated_at, r.created_at),
    'google', (select google_review_url from public.settings limit 1))
  from public.payments p
  left join public.customers c on c.phone = p.phone
  left join public.reviews r on r.payment_id = p.id
  where p_token ~ '^[0-9a-f]{24}$' and p.inv_token = p_token
$$;

drop function if exists public.review_submit(text, int, text);
create or replace function public.review_submit(p_token text, p_rating int, p_comment text,
  p_food int default null, p_service int default null, p_ambience int default null) returns boolean
language plpgsql security definer set search_path = public as $$
declare p record; c record;
begin
  if p_token is null or p_token !~ '^[0-9a-f]{24}$' then raise exception 'Invoice not found'; end if;
  if p_rating is null or p_rating not between 1 and 5 then raise exception 'Choose 1 to 5 stars'; end if;
  if (p_food is not null and p_food not between 1 and 5) or (p_service is not null and p_service not between 1 and 5)
     or (p_ambience is not null and p_ambience not between 1 and 5) then raise exception 'Choose 1 to 5 stars'; end if;
  select id, phone into p from public.payments where inv_token = p_token;
  if p.id is null then raise exception 'Invoice not found'; end if;
  select id, name into c from public.customers where phone = p.phone;
  insert into public.reviews(payment_id, rating, comment, customer_id, name, phone, food, service, ambience)
    values (p.id, p_rating, nullif(left(trim(coalesce(p_comment, '')), 1000), ''), c.id, c.name, p.phone, p_food, p_service, p_ambience)
  on conflict (payment_id) do update set rating = excluded.rating, comment = excluded.comment,
    food = excluded.food, service = excluded.service, ambience = excluded.ambience, updated_at = now();
  return true;
end $$;
revoke all on function public.review_submit(text, int, text, int, int, int) from public;
grant execute on function public.review_submit(text, int, text, int, int, int) to anon, authenticated;

-- public summary + latest reviews (no phone numbers, first name + initial)
create or replace function public.review_public(p_limit int default 20) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'count', (select count(*) from public.reviews),
    'avg', (select round(avg(rating)::numeric, 1) from public.reviews),
    'dist', (select jsonb_build_object('5', count(*) filter (where rating = 5), '4', count(*) filter (where rating = 4),
              '3', count(*) filter (where rating = 3), '2', count(*) filter (where rating = 2), '1', count(*) filter (where rating = 1)) from public.reviews),
    'list', coalesce((select jsonb_agg(x) from (
       select public.review_display_name(r.name) as name, r.rating, r.comment, r.food, r.service, r.ambience,
              coalesce(r.updated_at, r.created_at) as at
       from public.reviews r order by coalesce(r.updated_at, r.created_at) desc limit least(greatest(coalesce(p_limit, 20), 1), 50)) x), '[]'::jsonb))
$$;
revoke all on function public.review_public(int) from public;
grant execute on function public.review_public(int) to anon, authenticated;

-- owner list gets the three extra stars too
create or replace function public.review_list() returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  perform public.require_role(array['owner','manager']);
  return coalesce((select jsonb_agg(x order by x.at desc) from (
    select r.payment_id, r.rating, r.comment, r.name, r.phone, r.food, r.service, r.ambience, coalesce(r.updated_at, r.created_at) at,
           p.total, p.table_no, p.inv_token
    from public.reviews r join public.payments p on p.id = r.payment_id
    order by coalesce(r.updated_at, r.created_at) desc limit 200) x), '[]'::jsonb);
end $$;
