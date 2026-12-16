-- 027c: an old staff app could close a whole table that had two customers (one bill for both).
-- Now that is refused; each customer's payment must be taken on its own.
do $mig$ declare d text; begin
  d := pg_get_functiondef('public.settle_table(text,text,text,uuid)'::regprocedure);
  d := replace(d, $x$  v_one := v_cust is not null;$x$, $x$  v_one := v_cust is not null;
  if not v_one and (select count(distinct customer_id) from public.orders where table_no = p_table and not paid and status <> 'cancelled' and customer_id is not null) > 1 then
    raise exception 'This table has more than one customer. Refresh the app and take each customer''s payment separately.';
  end if;$x$);
  if position('more than one customer' in d) = 0 then raise exception 'patch did not apply'; end if;
  execute d;
end $mig$;
