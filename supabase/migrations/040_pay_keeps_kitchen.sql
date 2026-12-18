-- 040: taking payment no longer pulls an order out of the kitchen. Paid orders that are still new / cooking stay on the
-- kitchen board until the kitchen marks them ready; a ready order becomes served when paid (as before).
do $$ declare d text := pg_get_functiondef('public.settle_table(text,text,text,uuid)'::regprocedure);
  a text := 'status = case when status = ''cancelled'' then status else ''served'' end';
begin
  if (length(d) - length(replace(d, a, ''))) / length(a) <> 1 then raise exception 'settle_table changed'; end if;
  execute replace(d, a, 'status = case when status = ''ready'' then ''served'' else status end');
end $$;
