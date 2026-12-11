-- 023: "addon" tag = item is offered only as a cart suggestion (e.g. Dahi katori with paratha), never listed in the menu.
alter table public.menu_items drop constraint if exists menu_tags_ok;
alter table public.menu_items add constraint menu_tags_ok check (tags <@ array['bestseller','new','spicy','chef','addon']::text[]);
update public.menu_items set name_en='Dahi (small katori)', name_hi='दही (छोटी कटोरी)', desc_en='Small katori of curd with your paratha', desc_hi='पराठे के साथ छोटी कटोरी दही', tags='{addon}' where id='dahi10';
