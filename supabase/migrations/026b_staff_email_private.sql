-- 026b: staff emails are visible only to the owner (via staff_otp_emails); other staff read only basic columns.
revoke select on public.staff from anon, authenticated;
grant select (user_id, name, role, created_at, active, otp_on) on public.staff to authenticated;
create or replace function public.staff_otp_emails()
returns table(user_id uuid, otp_email text, otp_on boolean) language plpgsql security definer set search_path = '' as $$
begin
  perform public.require_role(array['owner']);
  return query select s.user_id, s.otp_email, s.otp_on from public.staff s where s.active;
end $$;
revoke all on function public.staff_otp_emails() from public, anon;
grant execute on function public.staff_otp_emails() to authenticated;
