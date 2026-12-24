-- Going back over finished chapters: how hard each one was, when it's time again, and how long to give it. The app
-- works these out when a chapter is ticked off or gone over (Core/Revision.swift). Safe to run again.

alter table fathom.chapters
  add column if not exists effort text check (effort in ('easy', 'medium', 'hard')),
  add column if not exists revised_at timestamptz,
  add column if not exists gap_days int check (gap_days between 1 and 3650),
  add column if not exists revise_minutes int check (revise_minutes between 5 and 180);

-- ── For the assistant ────────────────────────────────────────────────────────────────────────────────────────

-- Finished chapters and when to go over them again. One ticked off without saying how hard it was counts as medium.
create or replace view fathom.revisions with (security_invoker = true) as
select c.id as chapter_id, s.name as subject, c.number, c.title as chapter, c.effort as how_hard,
       to_char(coalesce(c.revised_at, c.done_at) at time zone st.timezone, 'Dy DD Mon') as last_over, x.due,
       case when x.due <= (now() at time zone st.timezone)::date then 'due' else 'waiting' end as state,
       coalesce(c.revise_minutes, 25) as minutes,
       (select to_char(min(b.start_at) at time zone st.timezone, 'Dy DD Mon HH24:MI') from fathom.blocks b
        where b.chapter_id = c.id and b.deleted_at is null and b.status = 'planned' and b.end_at > now() - interval '3 days') as planned,
       c.user_id
from fathom.chapters c
join fathom.settings st on st.user_id = c.user_id
join fathom.subjects s on s.id = c.subject_id and s.deleted_at is null
cross join lateral (select (coalesce(c.revised_at, c.done_at) at time zone st.timezone)::date + coalesce(c.gap_days, 4) as due) x
where c.done_at is not null and c.deleted_at is null
order by state, minutes desc, x.due;

-- Puts a chapter that's due into the plan, for as long as it should get. Refuses rather than crowding a day.
create or replace function fathom.plan_revision(chapter uuid, starts timestamptz) returns text
language plpgsql set search_path = '' as $$
declare r record; st fathom.settings; ends timestamptz; hit text; day date;
begin
  select v.*, c.subject_id, coalesce(c.revised_at, c.done_at) as since into r from fathom.revisions v join fathom.chapters c on c.id = v.chapter_id where v.chapter_id = plan_revision.chapter;
  if not found then raise exception 'No finished chapter %', chapter; end if;
  if r.planned is not null then raise exception '% is already planned for %.', r.chapter, r.planned; end if;
  if starts < now() then raise exception 'That time has gone.'; end if;
  select * into st from fathom.settings where user_id = r.user_id;
  ends := starts + make_interval(mins => r.minutes);
  day := (starts at time zone st.timezone)::date;
  if day < r.due then raise exception '% isn''t due until %.', r.chapter, to_char(r.due, 'Dy DD Mon'); end if;
  -- Taken out of the plan is a no, so it isn't put straight back.
  if exists (select 1 from fathom.blocks b where b.chapter_id = r.chapter_id and b.created_at > r.since
      and (b.deleted_at is not null or b.status = 'let_go') and b.updated_at > now() - interval '3 days') then
    raise exception 'They took % out of the plan. Leave it a few days.', r.chapter;
  end if;
  if (select count(*) from fathom.blocks b join fathom.chapters c on c.id = b.chapter_id
      where b.user_id = r.user_id and b.deleted_at is null and b.status <> 'let_go' and c.done_at < b.created_at
        and (b.start_at at time zone st.timezone)::date = day) >= 2 then
    raise exception 'That day has two revisions already, and two is plenty.';
  end if;
  select x.title into hit from (
    select coalesce(nullif(b.title, ''), 'another block') as title, b.start_at, b.end_at from fathom.blocks b
    where b.user_id = r.user_id and b.deleted_at is null and b.status = 'planned'
    union all
    select e.title, e.start_at, e.end_at from fathom.calendar_events e where e.user_id = r.user_id and e.deleted_at is null and not e.all_day
  ) x where x.start_at < ends and x.end_at > starts limit 1;
  if hit is not null then raise exception 'That overlaps %.', hit using hint = 'select * from fathom.free_slots(date, date, minutes) lists the open times.'; end if;
  insert into fathom.blocks (user_id, subject_id, chapter_id, start_at, end_at) values (r.user_id, r.subject_id, r.chapter_id, starts, ends);
  return r.chapter || ' is planned for ' || to_char(starts at time zone st.timezone, 'Dy DD Mon HH24:MI') || '–' || to_char(ends at time zone st.timezone, 'HH24:MI') || '.';
end $$;

revoke all on fathom.revisions from public, anon, authenticated;
grant select on fathom.revisions to service_role;
revoke all on function fathom.plan_revision(uuid, timestamptz) from public, anon, authenticated;
grant execute on function fathom.plan_revision(uuid, timestamptz) to service_role;
