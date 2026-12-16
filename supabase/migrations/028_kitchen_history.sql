-- 028: kitchen keeps a history of what it marked ready today (orders no longer vanish after "Ready")
alter table public.order_items add column if not exists ready_at timestamptz;

create or replace function public.kitchen_ready(p_order bigint, p_station text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public.require_role(array['owner','manager','kitchen']);
  update public.order_items set done = true, ready_at = coalesce(ready_at, now()) where order_id = p_order and station = p_station;
  update public.orders o set status = case when not exists(select 1 from public.order_items i where i.order_id = o.id and not i.done) then 'ready' else 'cooking' end
   where o.id = p_order and o.status in ('new','cooking');
end $$;

-- Today's (India time) orders with the dishes the kitchen has marked ready. No prices: kitchen staff must not see money.
create or replace function public.kitchen_history() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_from timestamptz := (date_trunc('day', now() at time zone 'Asia/Kolkata')) at time zone 'Asia/Kolkata';
begin
  perform public.require_role(array['owner','manager','kitchen']);
  return coalesce((
    select jsonb_agg(x order by x->>'last_ready' desc)
    from (
      select jsonb_build_object(
        'id', o.id, 'table_no', o.table_no, 'round', o.round, 'customer_name', o.customer_name,
        'online_id', o.online_id, 'created_at', o.created_at, 'status', o.status,
        'last_ready', max(coalesce(i.ready_at, o.created_at)),
        'items', jsonb_agg(jsonb_build_object('station', i.station, 'name_en', i.name_en, 'name_hi', i.name_hi,
                   'qty', i.qty, 'pass', i.pass, 'ready_at', coalesce(i.ready_at, o.created_at)) order by i.id)) as x
      from public.orders o join public.order_items i on i.order_id = o.id and i.done
      where o.created_at >= v_from and o.status <> 'cancelled'
      group by o.id
      order by max(coalesce(i.ready_at, o.created_at)) desc
      limit 300
    ) s), '[]'::jsonb);
end $$;

revoke execute on function public.kitchen_history() from public, anon;
grant execute on function public.kitchen_history() to authenticated;
