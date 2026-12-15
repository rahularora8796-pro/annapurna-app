-- 025: owner apni marzi ka login code rakh sake (apna aur kisi bhi staff ka). 15 Dec 2026.
-- Code: 8-16 akshar, A-Z aur 0-9 (space/symbol hat jaate hain, chhote-bade akshar barabar), kam se kam ek letter aur ek number, 4+ alag akshar.
-- Purana code band; naya code staff_invites mein sirf hash ke roop mein (staff-login edge function wahi padhta hai).
create or replace function public.set_login_code(p_user uuid, p_code text)
returns void language plpgsql security definer set search_path = '' as $$
declare s public.staff; v text := upper(regexp_replace(coalesce(p_code, ''), '[^A-Za-z0-9]', '', 'g'));
begin
  perform public.require_role(array['owner']);
  select * into s from public.staff where user_id = p_user and active;
  if not found then raise exception 'Staff not found'; end if;
  if char_length(v) < 8 or char_length(v) > 16 then raise exception 'The code must be 8 to 16 letters and numbers'; end if;
  if v !~ '[A-Z]' or v !~ '[0-9]' then raise exception 'Use at least one letter and one number in the code'; end if;
  if (select count(distinct c) from regexp_split_to_table(v, '') c) < 4 or v in ('12345678A','A12345678','ABCD1234','1234ABCD','PASSWORD1','ANNAPURNA1','ANNAPURNA123') then raise exception 'This code is too easy to guess. Choose another one'; end if;
  if exists(select 1 from public.staff_invites i where i.code_hash = public.code_hash(v) and not i.revoked and coalesce(i.target_user, i.used_by) is distinct from p_user) then
    raise exception 'This code is already used by someone else. Choose another one';
  end if;
  update public.staff_invites set revoked = true where (used_by = p_user or target_user = p_user) and not revoked;
  insert into public.staff_invites(code_hash, role, name, target_user) values (public.code_hash(v), s.role, s.name, p_user);
end $$;
revoke all on function public.set_login_code(uuid, text) from public, anon;
grant execute on function public.set_login_code(uuid, text) to authenticated;
