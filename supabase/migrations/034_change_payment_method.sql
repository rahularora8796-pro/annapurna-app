-- 034: owner/manager can correct a bill's payment method (Cash <-> UPI) after it was taken, e.g. UPI pressed by mistake.
-- The change is recorded on the bill (what it was, who changed it, when).
alter table public.payments add column if not exists method_was text, add column if not exists method_changed_at timestamptz, add column if not exists method_changed_by uuid;

create or replace function public.set_payment_method(p_id bigint, p_method text)
 returns text language plpgsql security definer set search_path to ''
as $function$
declare v_old text;
begin
  perform public.require_role(array['owner','manager']);
  if p_method not in ('cash','upi') then raise exception 'Invalid method'; end if;
  select method into v_old from public.payments where id = p_id for update;
  if v_old is null then raise exception 'Bill not found'; end if;
  if v_old not in ('cash','upi') then raise exception 'This bill''s payment cannot be changed'; end if;
  if v_old = p_method then return p_method; end if;
  update public.payments set method = p_method, method_was = coalesce(method_was, v_old), method_changed_at = now(), method_changed_by = (select auth.uid())
   where id = p_id;
  return p_method;
end $function$;
revoke all on function public.set_payment_method(bigint, text) from public;
grant execute on function public.set_payment_method(bigint, text) to authenticated;

-- today's fix by hand (owner asked): T8 9:18 pm Ravi pathak ₹30 paid cash, UPI pressed by mistake
update public.payments set method_was = 'upi', method_changed_at = now() where id = 92 and method = 'cash' and method_was is null;
