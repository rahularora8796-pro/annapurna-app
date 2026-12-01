-- Menu management from the staff app (owner + manager): description, tags, ordering, category edit/hide.
alter table public.menu_items
  add column if not exists desc_en text,
  add column if not exists desc_hi text,
  add column if not exists tags text[] not null default '{}';
alter table public.menu_items drop constraint if exists menu_desc_len;
alter table public.menu_items add constraint menu_desc_len check (char_length(coalesce(desc_en,'')) <= 300 and char_length(coalesce(desc_hi,'')) <= 300);
alter table public.menu_items drop constraint if exists menu_tags_ok;
alter table public.menu_items add constraint menu_tags_ok check (tags <@ array['bestseller','new','spicy','chef']::text[]);
alter table public.categories add column if not exists archived boolean not null default false;

-- Save a new order in one call: p_kind 'items' (ids of one category) or 'categories'.
create or replace function public.reorder_menu(p_kind text, p_ids text[])
returns void language plpgsql security definer set search_path = '' as $$
begin
  perform public.require_role(array['owner','manager']);
  if p_ids is null or array_length(p_ids,1) is null or array_length(p_ids,1) > 500 then
    raise exception 'Nothing to reorder';
  end if;
  if p_kind = 'items' then
    update public.menu_items m set sort = x.ord from unnest(p_ids) with ordinality as x(id, ord) where m.id = x.id;
  elsif p_kind = 'categories' then
    update public.categories c set sort = x.ord from unnest(p_ids) with ordinality as x(id, ord) where c.id = x.id;
  else
    raise exception 'Unknown list';
  end if;
end $$;
revoke all on function public.reorder_menu(text, text[]) from public, anon;
grant execute on function public.reorder_menu(text, text[]) to authenticated;

-- Hide a category (only when it has no dishes left on the menu), or show it again.
create or replace function public.set_category_hidden(p_id text, p_hidden boolean)
returns void language plpgsql security definer set search_path = '' as $$
begin
  perform public.require_role(array['owner','manager']);
  if p_hidden and exists (select 1 from public.menu_items where category_id = p_id and not coalesce(archived,false)) then
    raise exception 'Move or remove its dishes first';
  end if;
  update public.categories set archived = p_hidden where id = p_id;
end $$;
revoke all on function public.set_category_hidden(text, boolean) from public, anon;
grant execute on function public.set_category_hidden(text, boolean) to authenticated;
