-- A chapter can be marked as one they don't know: due the same day, before everything else, and not counted as done. Safe to run again.

alter table fathom.chapters drop constraint if exists chapters_effort_check;
alter table fathom.chapters add constraint chapters_effort_check check (effort in ('easy', 'medium', 'hard', 'dont_know'));
alter table fathom.chapters drop constraint if exists chapters_gap_days_check;
alter table fathom.chapters add constraint chapters_gap_days_check check (gap_days between 0 and 3650);
comment on column fathom.chapters.effort is 'easy, medium, hard, or dont_know: they don''t know it yet, so it isn''t done and comes before everything else.';

-- The same as in 0011, with chapters they don't know left out of chapters_done.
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
        (select count(*) from fathom.chapters c where c.id = any (e.chapter_ids) and c.done_at is not null and c.effort is distinct from 'dont_know') as chapters_done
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
