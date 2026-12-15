-- 026: Staff login mein email OTP (15 Dec 2026, user: "code verify ke baad hi open hona chahiye").
-- Code sahi hone ke baad, jis staff ka otp_on hai uske otp_email pe 6 ankon ka OTP (10 min) jaata hai;
-- OTP sahi hone par hi staff-login edge function session deta hai. Email Resend se (secret RESEND_API_KEY).
-- otp_on sirf tab chalu hota hai jab owner us email pe test OTP bhej ke sahi daal de (koi login se bahar na atke).
alter table public.staff
  add column if not exists otp_email text check (otp_email is null or otp_email ~* '^[^@\s]+@[^@\s]+\.[a-z]{2,}$'),
  add column if not exists otp_on boolean not null default false;

create table if not exists public.staff_otps (
  id bigserial primary key,
  user_id uuid not null references public.staff(user_id) on delete cascade,
  purpose text not null check (purpose in ('login','test')),
  code_hash text not null,
  email text not null,
  attempts integer not null default 0,
  expires_at timestamptz not null,
  used_at timestamptz,
  created_at timestamptz not null default now()
);
create index if not exists staff_otps_user on public.staff_otps(user_id, created_at desc);
alter table public.staff_otps enable row level security;
revoke all on public.staff_otps from anon, authenticated;

-- Owner: staff ka email rakhe / badle (badalte hi OTP band, dobara test karna hoga)
create or replace function public.set_staff_email(p_user uuid, p_email text)
returns void language plpgsql security definer set search_path = '' as $$
declare v text := lower(trim(coalesce(p_email, '')));
begin
  perform public.require_role(array['owner']);
  if not exists(select 1 from public.staff where user_id = p_user and active) then raise exception 'Staff not found'; end if;
  if v = '' then
    update public.staff set otp_email = null, otp_on = false where user_id = p_user;
    return;
  end if;
  if v !~* '^[^@\s]+@[^@\s]+\.[a-z]{2,}$' then raise exception 'Enter a valid email address'; end if;
  update public.staff set otp_email = v, otp_on = case when otp_email = v then otp_on else false end where user_id = p_user;
end $$;

-- Owner: OTP band karna
create or replace function public.set_staff_otp_off(p_user uuid)
returns void language plpgsql security definer set search_path = '' as $$
begin
  perform public.require_role(array['owner']);
  update public.staff set otp_on = false where user_id = p_user;
end $$;

revoke all on function public.set_staff_email(uuid, text), public.set_staff_otp_off(uuid) from public, anon;
grant execute on function public.set_staff_email(uuid, text), public.set_staff_otp_off(uuid) to authenticated;
