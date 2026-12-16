-- 027b: the "round" number on an order counts only that customer's open orders on the table
do $mig$ declare d text; begin
  d := pg_get_functiondef('public.place_order(text,jsonb,text,text,boolean,integer,integer,text,text)'::regprocedure);
  d := replace(d, $x$  select count(*) + 1 into v_round from public.orders where table_no = public.guest_table(p_table) and not paid and status <> 'cancelled';
  if v_round > 15 then raise exception 'Too many open orders on this table'; end if;
  v_cust := public.upsert_customer(p_name, p_phone, p_offers, p_bday_day, p_bday_month, p_source, p_campaign);$x$,
  $x$  if (select count(*) from public.orders where table_no = public.guest_table(p_table) and not paid and status <> 'cancelled') >= 15 then raise exception 'Too many open orders on this table'; end if;
  v_cust := public.upsert_customer(p_name, p_phone, p_offers, p_bday_day, p_bday_month, p_source, p_campaign);
  select count(*) + 1 into v_round from public.orders where table_no = public.guest_table(p_table) and not paid and status <> 'cancelled' and customer_id = v_cust;$x$);
  if position('and customer_id = v_cust;' in d) = 0 then raise exception 'place_order patch did not apply'; end if;
  execute d;
end $mig$;
