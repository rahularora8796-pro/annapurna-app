-- 053: business day. The cafe's day runs 4:00 AM to 4:00 AM (IST), so orders, bills, stock and
-- expenses after midnight (before closing) count in the same day, not the next date.
create or replace function public.biz_date(ts timestamptz) returns date language sql stable as $$
  select ((ts at time zone 'Asia/Kolkata') - interval '4 hours')::date
$$;
create or replace function public.biz_start(d date) returns timestamptz language sql stable as $$
  select (d::timestamp + interval '4 hours') at time zone 'Asia/Kolkata'
$$;

do $m$
declare fn text; src text; new text; n int; total int := 0;
begin
  foreach fn in array array['ist_today','owner_report','owner_channel_sales','staff_core','kitchen_history','stock_day',
    'calc_bill','place_order','thali_pass_status','thali_pass_list','record_expense','record_purchase',
    'record_supplier_payment','clock_in','save_shift'] loop
    for src in select pg_get_functiondef(p.oid) from pg_proc p join pg_namespace s on s.oid = p.pronamespace
               where s.nspname = 'public' and p.proname = fn and p.prokind = 'f' loop
      new := src;
      new := regexp_replace(new, '\(date_trunc\(''day'', now\(\) at time zone ''Asia/Kolkata''\)\) at time zone ''Asia/Kolkata''',
                            'public.biz_start(public.biz_date(now()))', 'g');
      new := regexp_replace(new, 'date_trunc\(''month'', created_at at time zone ''Asia/Kolkata''\)',
                            'date_trunc(''month'', public.biz_date(created_at)::timestamp)', 'g');
      new := regexp_replace(new, '\(d \+ 1\)::timestamp at time zone ''Asia/Kolkata''', 'public.biz_start(d + 1)', 'g');
      new := regexp_replace(new, '([^a-z_])d::timestamp at time zone ''Asia/Kolkata''', '\1public.biz_start(d)', 'g');
      new := regexp_replace(new, '\(\s*([a-z_]+(\.[a-z_]+)?\(?\)?)\s+at time zone ''Asia/Kolkata''\s*\)::date', 'public.biz_date(\1)', 'g');
      if new = src then raise exception 'nothing changed in %', fn; end if;
      if new ~ 'Asia/Kolkata''\s*\)::date' then raise exception 'left a calendar date in %', fn; end if;
      execute new; total := total + 1;
    end loop;
  end loop;
  raise notice 'patched % functions', total;
end $m$;
