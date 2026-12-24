-- 050: reviews from the invoice email / invoice page.
-- The invoice email has 5 stars; each opens annapurnaindore.com/review/?t=<invoice token>&r=<stars>.
-- The customer can add a comment and change the review later (one review per bill).
-- With 4-5 stars the page also offers the Google review link from settings.google_review_url.

alter table public.settings add column if not exists google_review_url text;

create table if not exists public.reviews (
  payment_id bigint primary key references public.payments(id) on delete cascade,
  rating smallint not null check (rating between 1 and 5),
  comment text check (length(comment) <= 1000),
  customer_id uuid references public.customers(id) on delete set null,
  name text,
  phone text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
alter table public.reviews enable row level security;
drop policy if exists "owner manager read reviews" on public.reviews;
create policy "owner manager read reviews" on public.reviews for select to authenticated
  using (public.my_role() in ('owner','manager'));
create index if not exists reviews_created_idx on public.reviews(created_at desc);

-- review page: bill number, first name and the review given so far
create or replace function public.review_get(p_token text) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'no', 'ANP-' || to_char(p.created_at at time zone 'Asia/Kolkata', 'YYMM') || '-' || lpad(p.id::text, 5, '0'),
    'name', split_part(coalesce(c.name, ''), ' ', 1),
    'rating', r.rating, 'comment', r.comment,
    'google', (select google_review_url from public.settings limit 1))
  from public.payments p
  left join public.customers c on c.phone = p.phone
  left join public.reviews r on r.payment_id = p.id
  where p_token ~ '^[0-9a-f]{24}$' and p.inv_token = p_token
$$;
revoke all on function public.review_get(text) from public;
grant execute on function public.review_get(text) to anon, authenticated;

create or replace function public.review_submit(p_token text, p_rating int, p_comment text) returns boolean
language plpgsql security definer set search_path = public as $$
declare p record; c record;
begin
  if p_token is null or p_token !~ '^[0-9a-f]{24}$' then raise exception 'Invoice not found'; end if;
  if p_rating is null or p_rating not between 1 and 5 then raise exception 'Choose 1 to 5 stars'; end if;
  select id, phone into p from public.payments where inv_token = p_token;
  if p.id is null then raise exception 'Invoice not found'; end if;
  select id, name into c from public.customers where phone = p.phone;
  insert into public.reviews(payment_id, rating, comment, customer_id, name, phone)
    values (p.id, p_rating, nullif(left(trim(coalesce(p_comment, '')), 1000), ''), c.id, c.name, p.phone)
  on conflict (payment_id) do update set rating = excluded.rating, comment = excluded.comment, updated_at = now();
  return true;
end $$;
revoke all on function public.review_submit(text, int, text) from public;
grant execute on function public.review_submit(text, int, text) to anon, authenticated;

-- owner / manager: latest reviews with the bill
create or replace function public.review_list() returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  perform public.require_role(array['owner','manager']);
  return coalesce((select jsonb_agg(x order by x.at desc) from (
    select r.payment_id, r.rating, r.comment, r.name, r.phone, coalesce(r.updated_at, r.created_at) at,
           p.total, p.table_no, p.inv_token
    from public.reviews r join public.payments p on p.id = r.payment_id
    order by coalesce(r.updated_at, r.created_at) desc limit 200) x), '[]'::jsonb);
end $$;
revoke all on function public.review_list() from public, anon;
grant execute on function public.review_list() to authenticated;
