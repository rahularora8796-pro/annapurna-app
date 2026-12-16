-- 028: a customer's profile on their own phone, without any sign-in.
-- The phone that placed an order at a table gets a private device key (only its hash is stored).
-- With that key, the phone can see the customer's points, past bills and running orders.
-- Someone who only knows the mobile number cannot see anything.
create table if not exists public.customer_devices (
  id bigserial primary key,
  customer_id uuid not null references public.customers(id) on delete cascade,
  key_hash text not null unique,
  created_at timestamptz not null default now(),
  last_seen timestamptz not null default now()
);
create index if not exists customer_devices_cust on public.customer_devices(customer_id);
alter table public.customer_devices enable row level security;
revoke all on public.customer_devices from anon, authenticated;

-- give this phone a key: only right after this mobile number ordered at this table (QR scanned)
create or replace function public.guest_claim(p_table text, p_phone text)
returns text language plpgsql security definer set search_path = '' as $$
declare v_tb text := public.guest_table(p_table); v_phone text := regexp_replace(coalesce(p_phone, ''), '\D', '', 'g'); v_cust uuid; v_key text;
begin
  if v_phone !~ '^[6-9][0-9]{9}$' then raise exception 'Invalid phone'; end if;
  select id into v_cust from public.customers where phone = v_phone;
  if v_cust is null or not exists(select 1 from public.orders o where o.customer_id = v_cust and o.table_no = v_tb and o.status <> 'cancelled'
                                  and (not o.paid or o.created_at > now() - interval '6 hours')) then
    raise exception 'No order found';
  end if;
  v_key := encode(extensions.gen_random_bytes(24), 'hex');
  insert into public.customer_devices(customer_id, key_hash) values (v_cust, encode(extensions.digest(v_key, 'sha256'), 'hex'));
  delete from public.customer_devices where customer_id = v_cust
    and id not in (select id from public.customer_devices where customer_id = v_cust order by id desc limit 10);
  return v_key;
end $$;
revoke all on function public.guest_claim(text, text) from public;
grant execute on function public.guest_claim(text, text) to anon, authenticated;

-- the profile: points, visits, spend, running orders, last 20 bills with dishes
create or replace function public.guest_profile(p_phone text, p_key text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_phone text := regexp_replace(coalesce(p_phone, ''), '\D', '', 'g'); c public.customers; v_dev bigint;
begin
  select d.id into v_dev from public.customer_devices d join public.customers x on x.id = d.customer_id
   where x.phone = v_phone and d.key_hash = encode(extensions.digest(coalesce(p_key, ''), 'sha256'), 'hex');
  if v_dev is null then raise exception 'Profile not found'; end if;
  update public.customer_devices set last_seen = now() where id = v_dev;
  select * into c from public.customers where phone = v_phone;
  return jsonb_build_object('name', c.name, 'phone', c.phone, 'points', c.points, 'visits', c.visits, 'spent', c.total_spent, 'since', c.created_at,
    'running', coalesce((select jsonb_agg(jsonb_build_object('id', o.id, 'table_no', o.table_no, 'status', o.status, 'subtotal', o.subtotal,
        'items', (select jsonb_agg(jsonb_build_object('item_id', i.item_id, 'name_en', i.name_en, 'name_hi', i.name_hi, 'qty', i.qty, 'price', i.price) order by i.id) from public.order_items i where i.order_id = o.id)) order by o.id)
      from public.orders o where o.customer_id = c.id and not o.paid and o.status <> 'cancelled'), '[]'::jsonb),
    'bills', coalesce((select jsonb_agg(jsonb_build_object('at', p.created_at, 'table_no', p.table_no, 'total', p.total, 'method', p.method, 'discount', p.discount, 'points_used', p.points_used, 'items', p.items) order by p.created_at desc)
      from (select * from public.payments where phone = c.phone order by created_at desc limit 20) p), '[]'::jsonb));
end $$;
revoke all on function public.guest_profile(text, text) from public;
grant execute on function public.guest_profile(text, text) to anon, authenticated;
