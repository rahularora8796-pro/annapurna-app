-- 029: reward points can be used only on a bill of settings.points_min_bill (₹200) or more
alter table public.settings add column if not exists points_min_bill integer not null default 200 check (points_min_bill >= 0);
do $mig$ declare d text; begin
  d := pg_get_functiondef('public.calc_bill(text,text,text,boolean,boolean)'::regprocedure);
  d := replace(d, $x$v_today date := (now() at time zone 'Asia/Kolkata')::date; v_cust uuid;$x$,
                  $x$v_today date := (now() at time zone 'Asia/Kolkata')::date; v_cust uuid; v_min int := coalesce((select points_min_bill from public.settings where id = 1), 200);$x$);
  d := replace(d, $x$if coalesce(p_use_points, false) then v_used$x$, $x$if coalesce(p_use_points, false) and v_sub >= v_min then v_used$x$);
  d := replace(d, $x$'points', v_pts, 'points_used'$x$, $x$'points', v_pts, 'points_min', v_min, 'points_used'$x$);
  if position('v_sub >= v_min' in d) = 0 or position('''points_min''' in d) = 0 then raise exception 'patch did not apply'; end if;
  execute d;
end $mig$;
