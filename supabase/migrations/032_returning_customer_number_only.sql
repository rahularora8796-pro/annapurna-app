-- 032: a returning customer only types their mobile number; the name already saved for that number is used.
-- guest_known says only yes/no for a number (never the name).

create or replace function public.upsert_customer(p_name text, p_phone text, p_offers boolean, p_bday_day integer, p_bday_month integer, p_source text, p_campaign text)
 returns uuid language plpgsql security definer set search_path to ''
as $function$
declare v_id uuid; v_name text := trim(coalesce(p_name, '')); v_phone text := regexp_replace(coalesce(p_phone, ''), '\D', '', 'g');
begin
  if v_phone !~ '^[6-9][0-9]{9}$' then raise exception 'Please enter a valid 10-digit mobile number'; end if;
  if v_name = '' then select name into v_name from public.customers where phone = v_phone; v_name := trim(coalesce(v_name, '')); end if;
  if char_length(v_name) not between 2 and 60 then raise exception 'Please enter your name'; end if;
  if p_bday_day is not null and (p_bday_day not between 1 and 31 or p_bday_month is null or p_bday_month not between 1 and 12) then p_bday_day := null; p_bday_month := null; end if;
  insert into public.customers(phone, name, offers_ok, consent_at, birthday_day, birthday_month, first_source, first_campaign)
  values (v_phone, v_name, true, now(), p_bday_day, p_bday_month, left(nullif(p_source, ''), 60), left(nullif(p_campaign, ''), 100))
  on conflict (phone) do update set name = excluded.name,
     birthday_day = coalesce(excluded.birthday_day, public.customers.birthday_day),
     birthday_month = coalesce(excluded.birthday_month, public.customers.birthday_month),
     first_source = coalesce(public.customers.first_source, excluded.first_source),
     first_campaign = coalesce(public.customers.first_campaign, excluded.first_campaign)
  returning id into v_id;
  return v_id;
end $function$;

-- the order carries the customer's saved name (the name box may be left empty by a returning customer)
do $$ declare d text := pg_get_functiondef('public.place_order(text,jsonb,text,text,boolean,integer,integer,text,text)'::regprocedure); begin
  if position('values (public.guest_table(p_table), v_round, v_cust, trim(p_name))' in d) = 0 then raise exception 'place_order changed; patch by hand'; end if;
  execute replace(d, 'values (public.guest_table(p_table), v_round, v_cust, trim(p_name))',
                     'values (public.guest_table(p_table), v_round, v_cust, (select c.name from public.customers c where c.id = v_cust))');
end $$;

create or replace function public.guest_known(p_phone text)
 returns boolean language sql stable security definer set search_path to ''
as $function$
  select exists(select 1 from public.customers
                 where phone = regexp_replace(coalesce(p_phone, ''), '\D', '', 'g') and phone ~ '^[6-9][0-9]{9}$' and char_length(trim(coalesce(name, ''))) >= 2)
$function$;
revoke all on function public.guest_known(text) from public;
grant execute on function public.guest_known(text) to anon, authenticated;

-- 032b (applied separately): bookings, online orders and thali passes also store the customer's saved name
do $$ declare f text; d text; begin
  foreach f in array array['create_booking','place_online_order','request_thali_pass','thali_pass_new'] loop
    select pg_get_functiondef(p.oid) into d from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = f;
    if position('trim(p_name)' in d) = 0 then raise exception '% has no trim(p_name)', f; end if;
    execute replace(d, 'trim(p_name)', '(select c.name from public.customers c where c.id = v_cust)');
  end loop;
end $$;
