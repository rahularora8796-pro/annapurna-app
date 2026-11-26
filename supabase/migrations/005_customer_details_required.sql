-- Name + mobile required on every order; saved in customers; phone visible only to owner/manager
alter table public.customers add column id uuid not null default gen_random_uuid() unique,
  add column name text, add column offers_ok boolean not null default false, add column consent_at timestamptz;
alter table public.orders add column customer_id uuid references public.customers(id), add column customer_name text;
create index orders_customer_idx on public.orders(customer_id);
drop policy "staff see customers" on public.customers;
create policy "owner sees customers" on public.customers for select to authenticated
  using ((select public.my_role()) in ('owner','manager'));
-- place_order(p_table, p_items, p_name, p_phone, p_offers) now validates name (2-60 chars) and
-- Indian mobile (^[6-9][0-9]{9}$), upserts the customer and stores customer_id/customer_name on the order.
-- settle_table credits points to the bill phone, else to the phone given with the order.
-- Full function bodies are in the Supabase migration history (005_customer_details_required).
