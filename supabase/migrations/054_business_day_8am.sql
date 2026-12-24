-- 054: the cafe's new day starts at 8 AM (IST), not 4 AM (user's choice).
create or replace function public.biz_date(ts timestamptz) returns date language sql stable as $$
  select ((ts at time zone 'Asia/Kolkata') - interval '8 hours')::date
$$;
create or replace function public.biz_start(d date) returns timestamptz language sql stable as $$
  select (d::timestamp + interval '8 hours') at time zone 'Asia/Kolkata'
$$;
