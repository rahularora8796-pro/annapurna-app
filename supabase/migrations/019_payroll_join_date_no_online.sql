-- 019: salary counts from the day a person joined; monthly pay is not cut for days nobody marked
--      (only marked absence, unpaid leave and half days cut it); online delivery/takeaway switched off.

create or replace function public.payroll(p_month date)
 returns jsonb
 language plpgsql
 stable security definer
 set search_path to ''
as $function$
declare m0 date := date_trunc('month', p_month)::date; m1 date := (date_trunc('month', p_month) + interval '1 month - 1 day')::date;
  v_basis_end date; r jsonb;
begin
  perform public.require_role(array['owner']);
  v_basis_end := least(m1, public.ist_today());
  if v_basis_end < m0 then v_basis_end := m0 - 1; end if;
  with st as (select s.user_id, s.name, s.role, p.pay_type, p.amount, coalesce(p.paid_leaves, 0) paid_leaves,
                greatest(m0, (s.created_at at time zone 'Asia/Kolkata')::date) d0
              from public.staff s left join public.staff_pay p using (user_id)
              where s.role <> 'owner' and (s.active or exists(select 1 from public.attendance a0 where a0.user_id = s.user_id and a0.work_date between m0 and m1)
                     or exists(select 1 from public.salary_payments sp0 where sp0.user_id = s.user_id and sp0.month = m0))),
  calc as (
    select st.*, (m1 - m0 + 1) dim, greatest(v_basis_end - st.d0 + 1, 0) basis,
      (select count(distinct a.work_date) from public.attendance a where a.user_id = st.user_id and a.work_date between m0 and v_basis_end) worked,
      (select coalesce(sum(extract(epoch from (coalesce(a.clock_out, now()) - a.clock_in))), 0) / 3600.0 from public.attendance a where a.user_id = st.user_id and a.work_date between m0 and v_basis_end) hours,
      (select count(*) from public.leaves l where l.user_id = st.user_id and l.status = 'approved' and l.kind in ('leave','sick') and l.leave_date between st.d0 and v_basis_end) leaves,
      (select count(*) from public.leaves l where l.user_id = st.user_id and l.status = 'approved' and l.kind = 'half_day' and l.leave_date between st.d0 and v_basis_end) half_days,
      (select count(*) from public.leaves l where l.user_id = st.user_id and l.status = 'approved' and l.kind = 'weekly_off' and l.leave_date between st.d0 and v_basis_end) weekly_off,
      (select count(*) from public.leaves l where l.user_id = st.user_id and l.status = 'approved' and l.kind = 'absent' and l.leave_date between st.d0 and v_basis_end) absent,
      (select count(*) from generate_series(st.d0, v_basis_end, interval '1 day') g(d)
         where not exists(select 1 from public.attendance a where a.user_id = st.user_id and a.work_date = g.d::date)
           and not exists(select 1 from public.leaves l where l.user_id = st.user_id and l.status = 'approved' and l.leave_date = g.d::date)) unmarked,
      (select coalesce(sum(amount), 0) from public.salary_payments sp where sp.user_id = st.user_id and sp.month = m0 and not sp.voided and sp.kind = 'advance') advances,
      (select coalesce(sum(amount), 0) from public.salary_payments sp where sp.user_id = st.user_id and sp.month = m0 and not sp.voided and sp.kind = 'salary') paid,
      (select coalesce(sum(amount), 0) from public.salary_payments sp where sp.user_id = st.user_id and sp.month = m0 and not sp.voided and sp.kind = 'bonus') bonus
    from st),
  pay as (
    select calc.*, least(leaves, paid_leaves) paid_leave_used, greatest(leaves - paid_leaves, 0) unpaid_leaves,
      case pay_type
        when 'monthly' then round(amount / dim * greatest(basis - (absent + greatest(leaves - paid_leaves, 0) + 0.5 * half_days), 0), 0)
        when 'daily' then round(amount * greatest(worked - 0.5 * half_days, 0), 0)
        when 'hourly' then round(amount * hours, 0)
        else null end gross,
      case pay_type
        when 'monthly' then round(amount / dim * (m1 - d0 + 1), 0)
        else null end month_pay
    from calc)
  select coalesce(jsonb_agg(jsonb_build_object('user_id', user_id, 'name', name, 'role', role, 'pay_type', pay_type, 'amount', amount, 'paid_leaves', paid_leaves,
    'days_in_month', dim, 'basis_days', basis, 'joined', d0, 'worked', worked, 'hours', round(hours::numeric, 1), 'leaves', leaves, 'paid_leave_used', paid_leave_used, 'unpaid_leaves', unpaid_leaves,
    'half_days', half_days, 'weekly_off', weekly_off, 'absent', absent, 'unmarked', unmarked, 'gross', gross, 'month_pay', month_pay, 'advances', advances, 'paid', paid, 'bonus', bonus,
    'due', case when gross is null then null else gross - advances - paid end) order by case role when 'manager' then 1 when 'kitchen' then 2 else 3 end, name), '[]'::jsonb)
  into r from pay;
  return jsonb_build_object('month', m0, 'until', v_basis_end, 'staff', r);
end $function$;

-- online ordering removed (owner, 4 Dec): customers order only after scanning a table QR
update public.settings set delivery_on = false, takeaway_on = false, online_paused = true where id = 1;
