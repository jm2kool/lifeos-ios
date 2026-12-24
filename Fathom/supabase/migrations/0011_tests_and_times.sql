-- Revision that knows about tests, scores for tests and past papers, how a test went, and when they focus best. Safe to run again.

alter table fathom.chapters add column if not exists skipped_at timestamptz;
alter table fathom.tests
  add column if not exists minutes int,
  add column if not exists score numeric,
  add column if not exists out_of numeric,
  add column if not exists debriefed_at timestamptz;
alter table fathom.sessions
  add column if not exists test_id uuid references fathom.tests on delete set null,
  add column if not exists score numeric,
  add column if not exists out_of numeric;
create index if not exists sessions_test on fathom.sessions (test_id);
comment on column fathom.chapters.skipped_at is 'When they last said not today.';
comment on column fathom.tests.minutes is 'How long the paper is.';
comment on column fathom.tests.debriefed_at is 'When they said how it went, or that they''d rather not.';
comment on column fathom.sessions.test_id is 'The test this dive was a past paper for.';

-- The day to go over a chapter again, the same way as Chapter.due in Core/Revision.swift: nothing on the day of a test or after
-- the last one it's in, and a hard one always comes back three days before. Null means it isn't coming back.
create or replace function fathom.due_day(c fathom.chapters, zone text) returns date
language plpgsql stable set search_path = '' as $$
declare last timestamptz := coalesce(c.revised_at, c.done_at); usual date; done timestamptz; ahead boolean := false; day date; eve timestamptz;
begin
  if last is null then return null; end if;
  usual := (last at time zone zone)::date + coalesce(c.gap_days, 4);
  select max(least(t.done_at, t.held_at)) into done from fathom.tests t where t.user_id = c.user_id and t.deleted_at is null and c.id = any (t.chapter_ids);
  if done is null then return usual; end if;
  for day in select (t.held_at at time zone zone)::date from fathom.tests t
    where t.user_id = c.user_id and t.deleted_at is null and c.id = any (t.chapter_ids) and t.done_at is null and t.held_at > now() order by t.held_at
  loop
    ahead := true;
    if usual < day then return usual; end if;
    eve := ((day - 3)::timestamp) at time zone zone;
    if c.effort = 'hard' and last < eve and coalesce(c.skipped_at, '-infinity') < eve then return day - 3; end if;
  end loop;
  -- Gone over since the last of its tests, so it's wanted again.
  if not ahead and last >= done then return usual; end if;
  return null;
end $$;
revoke all on function fathom.due_day(fathom.chapters, text) from public, anon, authenticated;
grant execute on function fathom.due_day(fathom.chapters, text) to service_role;

-- The same view as in 0010, with the day from due_day. State 'over' is a chapter with no test left to go over it for.
create or replace view fathom.revisions with (security_invoker = true) as
select c.id as chapter_id, s.name as subject, c.number, c.title as chapter, c.effort as how_hard,
       to_char(coalesce(c.revised_at, c.done_at) at time zone st.timezone, 'Dy DD Mon') as last_over, x.due,
       case when x.due is null then 'over' when x.due <= (now() at time zone st.timezone)::date then 'due' else 'waiting' end as state,
       coalesce(c.revise_minutes, 25) as minutes,
       (select to_char(min(b.start_at) at time zone st.timezone, 'Dy DD Mon HH24:MI') from fathom.blocks b
        where c.id = any (b.chapter_ids) and b.deleted_at is null and b.status = 'planned' and b.end_at > now() - interval '3 days') as planned,
       c.user_id
from fathom.chapters c
join fathom.settings st on st.user_id = c.user_id
join fathom.subjects s on s.id = c.subject_id and s.deleted_at is null
cross join lateral (select fathom.due_day(c, st.timezone) as due) x
where c.done_at is not null and c.deleted_at is null
order by state, minutes desc, x.due;

-- The same as in 0010, and never on the day of its test or after.
create or replace function fathom.plan_revision(chapter uuid, starts timestamptz) returns text
language plpgsql set search_path = '' as $$
declare exam record; r record; st fathom.settings; ends timestamptz; hit text; day date;
begin
  select v.*, c.subject_id, coalesce(c.revised_at, c.done_at) as since into r from fathom.revisions v join fathom.chapters c on c.id = v.chapter_id where v.chapter_id = plan_revision.chapter;
  if not found then raise exception 'Nobody has said how hard chapter % is yet, so it has no due day.', chapter; end if;
  if r.planned is not null then raise exception '% is already planned for %.', r.chapter, r.planned; end if;
  if starts < now() then raise exception 'That time has gone.'; end if;
  select * into st from fathom.settings where user_id = r.user_id;
  if r.due is null then raise exception '% isn''t coming back: its tests are over, or the next one is too close.', r.chapter; end if;
  ends := starts + make_interval(mins => r.minutes);
  day := (starts at time zone st.timezone)::date;
  if day < r.due then raise exception '% isn''t due until %.', r.chapter, to_char(r.due, 'Dy DD Mon'); end if;
  -- After the test is too late.
  select t.title, (t.held_at at time zone st.timezone)::date as held into exam from fathom.tests t
  where r.chapter_id = any (t.chapter_ids) and t.deleted_at is null and t.done_at is null and t.held_at > now() and (t.held_at at time zone st.timezone)::date > r.due
  order by t.held_at limit 1;
  if day >= exam.held then raise exception '% is on %, so % has to come before that.', exam.title, to_char(exam.held, 'Dy DD Mon'), r.chapter; end if;
  -- Taken out of the plan is a no, so it isn't put straight back.
  if exists (select 1 from fathom.blocks b where r.chapter_id = any (b.chapter_ids) and b.created_at > r.since
      and (b.deleted_at is not null or b.status = 'let_go') and b.updated_at > now() - interval '3 days') then
    raise exception 'They took % out of the plan. Leave it a few days.', r.chapter;
  end if;
  if (select count(*) from fathom.blocks b join fathom.chapters c on c.id = b.chapter_id
      where b.user_id = r.user_id and b.external_id is null and b.deleted_at is null and b.status <> 'let_go' and c.done_at < b.created_at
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

-- The same as in 0009, for chapters that aren't coming back too.
create or replace view fathom.inbox with (security_invoker = true) as
select r.id, to_char(r.created_at at time zone st.timezone, 'Dy DD Mon HH24:MI') as asked,
       r.message || case when r.wish = 'plan_revision' then
         E'\n\nitem_ids are chapters. How they stand now:\n' || coalesce((
           select string_agg('- ' || v.chapter || ' (' || v.subject || '), ' || coalesce(v.how_hard, 'medium') || coalesce(', due ' || to_char(v.due, 'Dy DD Mon'), ', no test left to plan it for') || ', ' || v.minutes || ' min, '
             || coalesce('already planned for ' || v.planned, 'chapter_id ' || v.chapter_id), E'\n' order by v.due, v.minutes desc, v.chapter_id)
           from fathom.revisions v where v.chapter_id = any (r.item_ids)), '- none of them are finished any more')
         || E'\nFor each one without a time, hardest first where two want the same day: find a time on its due day or soon after with fathom.free_slots(from_day, to_day, minutes), then select fathom.plan_revision(chapter_id, starts). It takes two a day at most, so spread them out. Then answer with the day and time each one got.'
       else '' end as message,
       r.wish, r.day, r.meal, r.item_ids,
       (select count(*) from fathom.clashes c where c.user_id = r.user_id and c.day = r.day and c.meal = r.meal) as still_clashing, r.created_at, r.user_id
from fathom.requests r join fathom.settings st on st.user_id = r.user_id
where r.status = 'open' and r.deleted_at is null
order by r.created_at;

-- Every score: tests that are over, and past papers under the test they were for.
create or replace view fathom.scores with (security_invoker = true) as
select x.kind, s.name as subject, x.title as test, to_char(x.at at time zone st.timezone, 'Dy DD Mon') as day, x.score, x.out_of,
       case when x.out_of > 0 then round(100 * x.score / x.out_of)::int end as percent, x.minutes, x.at, x.user_id
from (
  select 'test' as kind, t.user_id, t.subject_id, t.title, t.held_at as at, t.score, t.out_of, t.minutes from fathom.tests t where t.deleted_at is null and t.score is not null
  union all
  select 'paper', p.user_id, t.subject_id, t.title, p.started_at, p.score, p.out_of, p.focused_seconds / 60
  from fathom.sessions p join fathom.tests t on t.id = p.test_id where p.deleted_at is null and t.deleted_at is null
) x
join fathom.settings st on st.user_id = x.user_id
left join fathom.subjects s on s.id = x.subject_id
order by x.at desc;

-- When in the day dives go best, over the last 60 days, counted like Core/Rhythm.swift. Clean is never wandering off or coming up
-- early. Under three dives says nothing yet.
create or replace view fathom.focus_times with (security_invoker = true) as
select p.part, p.hours, count(x.id)::int as dives, count(x.id) filter (where x.clean)::int as clean,
       case when count(x.id) >= 3 then round(100.0 * count(x.id) filter (where x.clean) / count(x.id))::int end as clean_percent, st.user_id
from fathom.settings st
cross join (values (1, 'morning', '05:00-12:00', 5, 12), (2, 'afternoon', '12:00-17:00', 12, 17), (3, 'evening', '17:00-21:00', 17, 21), (4, 'night', '21:00-05:00', 21, 29)) p(n, part, hours, a, b)
left join lateral (
  select d.id, d.drift_count = 0 and (d.planned_minutes = 0 or d.focused_seconds * 10 >= d.planned_minutes * 60 * 9) as clean
  from fathom.sessions d
  where d.user_id = st.user_id and d.deleted_at is null and d.focused_seconds >= 60 and d.started_at > now() - interval '60 days'
    and (extract(hour from d.started_at at time zone st.timezone)::int + 19) % 24 + 5 between p.a and p.b - 1
) x on true
where st.deleted_at is null
group by st.user_id, p.n, p.part, p.hours
order by p.n;

-- The same function as in 0005, with what's due to be gone over again.
create or replace function public.fathom_widget(p_key text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare u uuid; s fathom.settings; today timestamptz; out jsonb;
begin
  update fathom.widget_keys set last_used_at = now()
  where key_hash = encode(sha256(convert_to(coalesce(p_key, ''), 'UTF8')), 'hex') returning user_id into u;
  if u is null then return jsonb_build_object('ok', false, 'message', 'That key no longer works. Copy a new one from Fathom.'); end if;
  select * into s from fathom.settings where user_id = u;
  today := date_trunc('day', now() at time zone s.timezone) at time zone s.timezone;

  select jsonb_build_object(
    'ok', true, 'as_of', now(), 'timezone', s.timezone, 'meals', coalesce(s.meal_days->to_char(now() at time zone s.timezone, 'YYYY-MM-DD'), s.meals), 'focus_minutes', s.focus_minutes, 'dive_minutes', coalesce(s.dive_minutes, s.focus_minutes), 'dive', s.dive,
    'reached', coalesce((select sum(round(x.focused_seconds / 60.0 * 4)::int + x.bonus_m) from fathom.sessions x where x.user_id = u and x.deleted_at is null), 0),
    'last_dive', (select max(x.ended_at) from fathom.sessions x where x.user_id = u and x.deleted_at is null and x.focused_seconds >= 300),
    -- a week back for the strays, a week on for the plan
    'blocks', coalesce((select jsonb_agg(jsonb_build_object('id', b.id, 'title', coalesce(nullif(b.title, ''), nullif(c.title, ''), j.name, 'Study'), 'subject', j.name,
        'color', coalesce(j.color, '#7FD6FF'), 'start', b.start_at, 'end', b.end_at, 'status', b.status, 'pushes', b.push_count, 'pushed_at', b.pushed_at) order by b.start_at)
      from fathom.blocks b left join fathom.subjects j on j.id = b.subject_id left join fathom.chapters c on c.id = b.chapter_id
      where b.user_id = u and b.deleted_at is null and b.status <> 'let_go' and b.end_at > now() - interval '4 days' and b.start_at < today + interval '8 days'), '[]'),
    'events', coalesce((select jsonb_agg(jsonb_build_object('title', e.title, 'start', e.start_at, 'end', e.end_at) order by e.start_at)
      from fathom.calendar_events e where e.user_id = u and e.deleted_at is null and not e.all_day and e.end_at > now() and e.start_at < today + interval '1 day'), '[]'),
    'week', (select jsonb_agg(jsonb_build_object('day', to_char(d, 'YYYY-MM-DD'), 'minutes', coalesce((select sum(x.focused_seconds) / 60 from fathom.sessions x
        where x.user_id = u and x.deleted_at is null and (x.started_at at time zone s.timezone)::date = d::date), 0)) order by d)
      from generate_series((now() at time zone s.timezone)::date - 6, (now() at time zone s.timezone)::date, interval '1 day') d),
    'met', (select jsonb_build_object('name', x.met, 'at', x.ended_at, 'during', x.title) from fathom.sessions x
      where x.user_id = u and x.deleted_at is null and x.met is not null order by x.ended_at desc limit 1),
    'tests', coalesce((select jsonb_agg(t) from (select e.title, e.held_at, coalesce(j.color, '#7FD6FF') as color, cardinality(e.chapter_ids) as chapters,
        (select count(*) from fathom.chapters c where c.id = any (e.chapter_ids) and c.done_at is not null) as chapters_done
      from fathom.tests e left join fathom.subjects j on j.id = e.subject_id
      where e.user_id = u and e.deleted_at is null and e.done_at is null and e.held_at > now() order by e.held_at limit 3) t), '[]'),
    -- due today and not in the plan, the same ones the app brings up
    'revisions', coalesce((select jsonb_agg(jsonb_build_object('id', v.chapter_id, 'title', coalesce(nullif(v.chapter, ''), 'Chapter ' || v.number), 'subject', v.subject, 'color', j.color, 'minutes', v.minutes, 'how_hard', v.how_hard)
        order by v.minutes desc, v.due, v.chapter_id)
      from fathom.revisions v join fathom.chapters c on c.id = v.chapter_id join fathom.subjects j on j.id = c.subject_id
      where v.user_id = u and v.state = 'due' and v.planned is null), '[]')
  ) into out;
  return out;
end $$;
revoke all on function public.fathom_widget(text) from public;
grant execute on function public.fathom_widget(text) to anon, authenticated;

revoke all on fathom.revisions, fathom.inbox, fathom.scores, fathom.focus_times from public, anon, authenticated;
grant select on fathom.revisions, fathom.inbox, fathom.scores, fathom.focus_times to service_role;
revoke all on function fathom.plan_revision(uuid, timestamptz) from public, anon, authenticated;
grant execute on function fathom.plan_revision(uuid, timestamptz) to service_role;
