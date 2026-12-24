-- One-time copy of subjects and chapters from Lumen (they keep their ids). Lumen's own tables are only read.
do $$
begin
  if to_regclass('lumen.subjects') is null then return; end if;
  insert into fathom.settings (user_id, timezone)
  select distinct s.user_id, coalesce(p.timezone, 'Asia/Kolkata')
  from lumen.subjects s left join lumen.preferences p on p.user_id = s.user_id
  on conflict (user_id) do nothing;
  insert into fathom.subjects (id, user_id, name, color, sort)
  select id, user_id, name, color, sort from lumen.subjects where not deleted
  on conflict (id) do nothing;
  insert into fathom.chapters (id, user_id, subject_id, number, title, sort)
  select c.id, c.user_id, c.subject_id, c.number, c.title, c.sort
  from lumen.chapters c join fathom.subjects s on s.id = c.subject_id where not c.deleted
  on conflict (id) do nothing;
end $$;
