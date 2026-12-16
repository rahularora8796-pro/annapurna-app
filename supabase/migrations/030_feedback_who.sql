-- 030: feedback remembers who gave it (customer, name, mobile)
alter table public.feedback add column if not exists customer_id uuid references public.customers(id) on delete set null,
  add column if not exists name text, add column if not exists phone text;
drop function if exists public.submit_feedback(text, text);
create function public.submit_feedback(p_table text, p_message text, p_phone text default null)
returns void language plpgsql security definer set search_path = '' as $$
declare v_tb text := public.guest_table(p_table); v_phone text := nullif(regexp_replace(coalesce(p_phone, ''), '\D', '', 'g'), ''); c public.customers;
begin
  if v_phone is not null then select * into c from public.customers where phone = v_phone; end if;
  -- an older app sends no number: use the customer who ordered last at this table in the last 3 hours
  if c.id is null then
    select x.* into c from public.orders o join public.customers x on x.id = o.customer_id
     where o.table_no = v_tb and o.created_at > now() - interval '3 hours' order by o.id desc limit 1;
  end if;
  insert into public.feedback(table_no, message, customer_id, name, phone) values (v_tb, left(trim(p_message), 1000), c.id, c.name, c.phone);
end $$;
grant execute on function public.submit_feedback(text, text, text) to anon, authenticated;
update public.feedback f set customer_id = (select o.customer_id from public.orders o
    where o.table_no = f.table_no and o.customer_id is not null and o.created_at <= f.created_at and o.created_at > f.created_at - interval '3 hours' order by o.id desc limit 1)
 where f.customer_id is null;
update public.feedback f set name = c.name, phone = c.phone from public.customers c where c.id = f.customer_id and f.name is null;
