-- Auto Hindi: cache for the translate edge function, Hindi offer title.
create table if not exists public.translations(
  src text primary key check (char_length(src) <= 500),
  hi text not null,
  created_at timestamptz not null default now());
alter table public.translations enable row level security;  -- only the edge function (service role) reads/writes
revoke all on public.translations from anon, authenticated;

alter table public.offers add column if not exists title_hi text;

-- bill previews also return the Hindi offer title
do $$
declare f record; def text;
begin
  for f in select p.oid from pg_proc p join pg_namespace n on n.oid = p.pronamespace
           where n.nspname = 'public' and pg_get_functiondef(p.oid) like '%''offer_title'', case when v_disc > 0 then v_off.title end%'
  loop
    def := pg_get_functiondef(f.oid);
    if position('offer_title_hi' in def) = 0 then
      def := replace(def, '''offer_title'', case when v_disc > 0 then v_off.title end',
                          '''offer_title'', case when v_disc > 0 then v_off.title end, ''offer_title_hi'', case when v_disc > 0 then coalesce(v_off.title_hi, v_off.title) end');
      execute def;
    end if;
  end loop;
end $$;
