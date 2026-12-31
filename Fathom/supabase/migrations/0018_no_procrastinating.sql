-- No procrastinating: how often a block can be put off, and what it costs after that. The same rule as Core/Delay.swift, for pushes that
-- come from here. The numbers and dates are in push_rule, and once more in Core/Delay.swift: change both. Safe to run again.

alter table fathom.blocks add column if not exists nudges int default 0 check (nudges >= 0);
alter table fathom.blocks add column if not exists moves int default 0 check (moves >= 0);
alter table fathom.blocks add column if not exists fine_m int default 0 check (fine_m >= 0);
alter table fathom.sessions add column if not exists fine_m int check (fine_m >= 0);
comment on column fathom.blocks.nudges is 'Free moves of up to 10 minutes used up. Set by push_block and the app only.';
comment on column fathom.blocks.moves is 'Longer moves used up. Set by push_block and the app only.';
comment on column fathom.blocks.fine_m is 'Metres its moves past the limit cost. Its dives sink at half speed until they are made up.';
comment on column fathom.sessions.fine_m is 'Metres of the block''s fine_m this dive made up. Out of bonus_m already. Written by the app only.';

-- An easy start, then harder from 20 January 2027. Nothing before 1 January 2027, 11:00 counts.
create or replace function fathom.push_rule(at timestamptz)
returns table (counts boolean, nudges int, moves int, busy_moves int, hit int)
language sql immutable set search_path = '' as $$
  select at >= timestamptz '2027-01-01 11:00+05:30', r.* from (values (3, 1, 2, 20), (2, 1, 1, 60)) r(nudges, moves, busy_moves, hit)
  where (r.hit = 20) = (at < timestamptz '2027-01-20 00:00+05:30');
$$;

-- Chapters finished on the day it is then, ticked off or dived. One gone over twice is one.
create or replace function fathom.finished_chapters(who uuid, at timestamptz) returns int
language sql stable set search_path = '' as $$
  with st as (select timezone as tz from fathom.settings where user_id = who)
  select count(distinct x.id)::int from (
    select unnest(case when b.chapter_ids = '{}' then array[b.id] else b.chapter_ids end) as id from fathom.blocks b, st
    where b.user_id = who and b.deleted_at is null and b.status = 'done' and (b.done_at at time zone st.tz)::date = (at at time zone st.tz)::date
    union all
    select s.chapter_id from fathom.sessions s, st
    where s.user_id = who and s.deleted_at is null and s.outcome = 'done' and s.chapter_id is not null and (s.ended_at at time zone st.tz)::date = (at at time zone st.tz)::date
  ) x;
$$;

-- The block as it would be after being put off until then. Changes nothing by itself. Earlier never counts.
create or replace function fathom.put_off(b fathom.blocks, new_start timestamptz, at timestamptz) returns fathom.blocks
language plpgsql stable set search_path = '' as $$
declare r record; allowed int; later interval := new_start - b.start_at;
begin
  b.end_at := new_start + (b.end_at - b.start_at);
  b.start_at := new_start;
  select * into r from fathom.push_rule(at);
  if later < interval '1 minute' or not r.counts then return b; end if;
  if later <= interval '10 minutes' and coalesce(b.nudges, 0) < r.nudges then
    b.nudges := coalesce(b.nudges, 0) + 1;
    return b;
  end if;
  allowed := case when fathom.finished_chapters(b.user_id, at) >= 2 then greatest(r.moves, r.busy_moves) else r.moves end;
  if coalesce(b.moves, 0) < allowed then b.moves := coalesce(b.moves, 0) + 1; else b.fine_m := coalesce(b.fine_m, 0) + r.hit; end if;
  b.push_count := b.push_count + 1;
  b.pushed_at := at;
  return b;
end $$;

-- The person put it off. The same as doing it in the app.
create or replace function fathom.push_block(block uuid, new_start timestamptz) returns fathom.blocks
language plpgsql set search_path = '' as $$
declare b fathom.blocks;
begin
  select * into b from fathom.blocks x where x.id = push_block.block and x.deleted_at is null for update;
  if not found then raise exception 'No block %', block; end if;
  b := fathom.put_off(b, new_start, now());
  update fathom.blocks x set start_at = b.start_at, end_at = b.end_at, push_count = b.push_count, pushed_at = b.pushed_at, nudges = b.nudges, moves = b.moves, fine_m = b.fine_m
  where x.id = b.id returning * into b;
  return b;
end $$;

-- As in 0014, but a new time for what wasn't done is a move like any other.
create or replace function fathom.replan(block uuid, chapter uuid, starts timestamptz, minutes int default null) returns text
language plpgsql set search_path = '' as $$
declare b fathom.blocks; p fathom.blocks; st fathom.settings; n int; ends timestamptz; hit text; what text; alone boolean;
begin
  select * into b from fathom.blocks x where x.id = replan.block and x.deleted_at is null and x.status = 'planned';
  if not found then raise exception 'No planned block %', block; end if;
  if chapter is null and b.chapter_ids <> '{}' then raise exception 'Say which of its chapters.'; end if;
  if chapter is not null and not chapter = any (b.chapter_ids) then raise exception 'That block isn''t for chapter %.', chapter; end if;
  if starts < now() then raise exception 'That time has gone.'; end if;
  select * into st from fathom.settings where user_id = b.user_id;
  n := greatest(1, cardinality(b.chapter_ids));
  alone := n = 1;
  ends := starts + make_interval(mins => coalesce(minutes, greatest(15, floor(extract(epoch from b.end_at - b.start_at) / 60 / n)::int)));
  select x.title into hit from (
    select coalesce(nullif(o.title, ''), c.title, 'another block') as title, o.start_at, o.end_at from fathom.blocks o left join fathom.chapters c on c.id = o.chapter_id
    where o.user_id = b.user_id and o.deleted_at is null and o.status = 'planned' and not (alone and o.id = b.id)
    union all
    select e.title, e.start_at, e.end_at from fathom.calendar_events e where e.user_id = b.user_id and e.deleted_at is null and not e.all_day
  ) x where x.start_at < ends and x.end_at > starts limit 1;
  if hit is not null then raise exception 'That overlaps %.', hit using hint = 'select * from fathom.free_slots(date, date, minutes) lists the open times.'; end if;
  p := fathom.put_off(b, starts, now());
  if alone then
    update fathom.blocks x set start_at = starts, end_at = ends, push_count = p.push_count, pushed_at = p.pushed_at, nudges = p.nudges, moves = p.moves, fine_m = p.fine_m where x.id = b.id;
  else
    update fathom.blocks x set chapter_ids = array_remove(x.chapter_ids, chapter), title = '' where x.id = b.id;
    -- What the old block owes stays with it.
    insert into fathom.blocks (user_id, subject_id, chapter_ids, test_id, start_at, end_at, push_count, pushed_at, nudges, moves, fine_m)
    values (b.user_id, b.subject_id, array[chapter], b.test_id, starts, ends, p.push_count, p.pushed_at, p.nudges, p.moves, coalesce(p.fine_m, 0) - coalesce(b.fine_m, 0));
  end if;
  what := coalesce((select c.title from fathom.chapters c where c.id = chapter), nullif(b.title, ''), 'It');
  return what || ' is planned for ' || to_char(starts at time zone st.timezone, 'Dy DD Mon HH24:MI') || '–' || to_char(ends at time zone st.timezone, 'HH24:MI') || '.';
end $$;

-- What each planned block has left, and what its next real move costs. For telling them before pushing one.
create or replace view fathom.push_limits with (security_invoker = true) as
select a.id, a.starts, a.subject, a.title, greatest(0, r.nudges - coalesce(b.nudges, 0)) as nudges_left, l.moves_left,
       case when not r.counts then 'free: moves count from 1 Jan 11:00' when l.moves_left > 0 then 'its stray grows' else r.hit || ' m off its dive, which sinks at half speed until they are made up' end as next_move_costs,
       greatest(0, coalesce(b.fine_m, 0) - (select coalesce(sum(s.fine_m), 0) from fathom.sessions s where s.block_id = b.id and s.deleted_at is null))::int as metres_owed,
       b.start_at, b.user_id
from fathom.agenda a
join fathom.blocks b on b.id = a.id
cross join lateral fathom.push_rule(now()) r
cross join lateral (select greatest(0, case when fathom.finished_chapters(b.user_id, now()) >= 2 then greatest(r.moves, r.busy_moves) else r.moves end - coalesce(b.moves, 0)) as moves_left) l
where b.status = 'planned';

revoke all on fathom.push_limits from public, anon, authenticated;
grant select on fathom.push_limits to service_role;
revoke all on function fathom.push_rule(timestamptz), fathom.finished_chapters(uuid, timestamptz), fathom.put_off(fathom.blocks, timestamptz, timestamptz),
  fathom.push_block(uuid, timestamptz), fathom.replan(uuid, uuid, timestamptz, int) from public, anon, authenticated;
grant execute on function fathom.push_rule(timestamptz), fathom.finished_chapters(uuid, timestamptz), fathom.put_off(fathom.blocks, timestamptz, timestamptz),
  fathom.push_block(uuid, timestamptz), fathom.replan(uuid, uuid, timestamptz, int) to service_role;
