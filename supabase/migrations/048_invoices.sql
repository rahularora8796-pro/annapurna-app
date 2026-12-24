-- 048: invoices. Every bill gets a secret link token; /invoice/?t=<token> shows a printable invoice (no GST).
-- The customer finds it under My profile → bills, staff in the bill details. Anyone with the link can open that
-- one invoice; the token is 24 random hex characters, so invoices cannot be guessed.
alter table public.payments add column if not exists inv_token text;
update public.payments set inv_token = encode(extensions.gen_random_bytes(12), 'hex') where inv_token is null;
alter table public.payments alter column inv_token set default encode(extensions.gen_random_bytes(12), 'hex');
alter table public.payments alter column inv_token set not null;
create unique index if not exists payments_inv_token_idx on public.payments(inv_token);

create or replace function public.invoice_get(p_token text)
 returns jsonb language sql stable security definer set search_path to ''
as $$
  select jsonb_build_object(
    'no', 'ANP-' || to_char(p.created_at at time zone 'Asia/Kolkata', 'YYMM') || '-' || lpad(p.id::text, 5, '0'),
    'at', p.created_at, 'table_no', p.table_no, 'channel', p.channel, 'method', p.method,
    'subtotal', coalesce(p.subtotal, p.total), 'discount', coalesce(p.discount, 0), 'offer_code', p.offer_code,
    'points_used', coalesce(p.points_used, 0), 'due', coalesce(p.due_amount, 0), 'total', p.total,
    'name', (select c.name from public.customers c where c.phone = p.phone),
    'phone', case when p.phone is null then null else 'XXXXXX' || right(p.phone, 4) end,
    'items', coalesce((select jsonb_agg(jsonb_build_object(
        'name_en', coalesce(m.name_en, case when i->>'item_id' = 'thali-pass' then 'Thali Pass' else i->>'item_id' end),
        'name_hi', coalesce(m.name_hi, case when i->>'item_id' = 'thali-pass' then 'थाली पास' else null end),
        'qty', (i->>'qty')::int, 'price', (i->>'price')::numeric, 'amount', (i->>'qty')::int * (i->>'price')::numeric) order by n)
      from jsonb_array_elements(p.items) with ordinality as e(i, n) left join public.menu_items m on m.id = i->>'item_id'), '[]'::jsonb),
    'shop', (select jsonb_build_object('address', s.address, 'phone', s.phone) from public.settings s where s.id = 1))
  from public.payments p where p.inv_token = p_token and length(p_token) >= 20;
$$;
revoke all on function public.invoice_get(text) from public;
grant execute on function public.invoice_get(text) to anon, authenticated;

-- My profile → bills carry their invoice link
do $$ declare d text := pg_get_functiondef('public.guest_profile(text,text)'::regprocedure);
  a text := $a$'points_used', p.points_used, 'items', p.items)$a$; b text := $b$'points_used', p.points_used, 'items', p.items, 'tok', p.inv_token)$b$;
begin
  if (length(d) - length(replace(d, a, ''))) / length(a) <> 1 then raise exception 'guest_profile: bills line not found once'; end if;
  execute replace(d, a, b);
end $$;
