-- 021: QR posters (no offer on the poster: owner's choice) around the market. Each poster spot has its own short code (?q=code).
-- Scans are counted (one per visitor per 30 min), and customers who later order carry first_source = 'qr-<code>'.
create table if not exists public.qr_spots (
  code text primary key check (code ~ '^[a-z0-9-]{2,30}$'),
  name text not null check (char_length(name) between 2 and 80),
  active boolean not null default true,
  created_at timestamptz not null default now()
);
create table if not exists public.qr_scans (
  id bigserial primary key,
  code text not null references public.qr_spots(code) on delete cascade,
  visitor text,
  at timestamptz not null default now()
);
create index if not exists qr_scans_code_at_idx on public.qr_scans(code, at);
alter table public.qr_spots enable row level security;
alter table public.qr_scans enable row level security;
revoke all on public.qr_spots, public.qr_scans from anon, authenticated;

-- guests: count a scan (silently ignores unknown or paused spots)
create or replace function public.log_scan(p_code text, p_visitor text) returns void
language plpgsql security definer set search_path = '' as $$
declare v text := left(regexp_replace(coalesce(p_visitor,''), '[^a-zA-Z0-9]', '', 'g'), 40);
begin
  if not exists (select 1 from public.qr_spots where code = p_code and active) then return; end if;
  if v <> '' and exists (select 1 from public.qr_scans where code = p_code and visitor = v and at > now() - interval '30 minutes') then return; end if;
  insert into public.qr_scans(code, visitor) values (p_code, nullif(v, ''));
end $$;
revoke all on function public.log_scan(text,text) from public;
grant execute on function public.log_scan(text,text) to anon, authenticated;

-- owner / manager: add a spot, pause it, see numbers
create or replace function public.qr_add_spot(p_name text) returns text
language plpgsql security definer set search_path = '' as $$
declare base text; c text; n int := 1;
begin
  perform public.require_role(array['owner','manager']);
  if char_length(trim(coalesce(p_name,''))) < 2 then raise exception 'Name is too short'; end if;
  base := left(trim(both '-' from regexp_replace(lower(trim(p_name)), '[^a-z0-9]+', '-', 'g')), 22);
  if char_length(base) < 2 then base := 'spot'; end if;
  c := base;
  while exists (select 1 from public.qr_spots where code = c) loop n := n + 1; c := base || '-' || n; end loop;
  insert into public.qr_spots(code, name) values (c, left(trim(p_name), 80));
  return c;
end $$;
create or replace function public.qr_set_active(p_code text, p_active boolean) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.require_role(array['owner','manager']);
  update public.qr_spots set active = p_active where code = p_code;
end $$;
create or replace function public.qr_stats() returns table(code text, name text, active boolean, created_at timestamptz,
  scans bigint, visitors bigint, scans_7d bigint, customers bigint, visits bigint, sales numeric)
language plpgsql security definer set search_path = '' as $$
begin
  perform public.require_role(array['owner','manager']);
  return query
  select s.code, s.name, s.active, s.created_at,
    (select count(*) from public.qr_scans q where q.code = s.code),
    (select count(distinct coalesce(q.visitor, q.id::text)) from public.qr_scans q where q.code = s.code),
    (select count(*) from public.qr_scans q where q.code = s.code and q.at > now() - interval '7 days'),
    (select count(*) from public.customers c where c.first_source = 'qr-' || s.code),
    (select coalesce(sum(c.visits),0)::bigint from public.customers c where c.first_source = 'qr-' || s.code),
    case when public.my_role() = 'owner' then (select coalesce(sum(c.total_spent),0)::numeric from public.customers c where c.first_source = 'qr-' || s.code) end
  from public.qr_spots s order by s.created_at;
end $$;
revoke all on function public.qr_add_spot(text), public.qr_set_active(text,boolean), public.qr_stats() from public, anon;
grant execute on function public.qr_add_spot(text), public.qr_set_active(text,boolean), public.qr_stats() to authenticated;

-- first 10 spots (9 Dec, Metro Tower + offices/hostels/gyms nearby + Mahalaxmi Nagar)
insert into public.qr_spots(code, name) values
 ('metro-lobby','Metro Tower — main entrance / lift lobby'),
 ('metro-parking','Metro Tower — parking / staircase'),
 ('winway','Winway World offices (next building)'),
 ('benchmark','Benchmark Business Park, Satya Sai Square'),
 ('giriraj','Giriraj Grande, Satya Sai Square (gyms)'),
 ('apollo','Apollo Premier, Vijay Nagar Square'),
 ('bhagyashree','Bhagyashree Colony hostels (behind Mangal City)'),
 ('mlx-garba','Mahalaxmi Nagar — near Garba Garden'),
 ('mlx-sector-r','Mahalaxmi Nagar — Sector R main road'),
 ('mlx-mbc','Mahalaxmi Business Centre')
on conflict (code) do nothing;
