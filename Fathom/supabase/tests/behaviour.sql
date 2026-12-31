\set ON_ERROR_STOP on
create function pg_temp.ok(what text, yes boolean) returns void language plpgsql as $$
begin if yes is distinct from true then raise exception 'FAILED: %', what; else raise notice 'ok  %', what; end if; end $$;
create function pg_temp.fails(what text, sql text, pattern text) returns void language plpgsql as $$
begin
  begin execute sql; exception when others then
    if sqlerrm ~* pattern then raise notice 'ok  %', what; return; else raise exception 'FAILED: % (got: %)', what, sqlerrm; end if; end;
  raise exception 'FAILED: % (nothing was raised)', what;
end $$;
create function pg_temp.sync(who text, since bigint, changes jsonb default '[]') returns jsonb language plpgsql as $$
declare r jsonb;
begin
  perform set_config('request.jwt.claim.sub', who, true);
  set local role authenticated;
  r := public.fathom_sync(since, changes);
  reset role;
  perform set_config('request.jwt.claim.sub', '', true);
  return r;
end $$;
\set A '''00000000-0000-0000-0000-00000000000a'''
\set B '''00000000-0000-0000-0000-00000000000b'''

begin;
select pg_temp.fails('nobody signed in cannot sync', 'select public.fathom_sync()', 'sign in');
select pg_temp.ok('first sync makes settings with the three meals', jsonb_array_length(pg_temp.sync(:A, 0)->'rows'->'settings'->0->'meals') = 3);

-- the assistant, without naming a user
insert into fathom.subjects (id, name, color) values ('10000000-0000-0000-0000-000000000001', 'Physics', '#5CC8FF');
insert into fathom.chapters (id, subject_id, number, title) values ('20000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000001', 4, 'Refraction');
insert into fathom.blocks (id, subject_id, chapter_id, start_at, end_at)
values ('30000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000001', '20000000-0000-0000-0000-000000000001', '2030-01-07 16:00+05:30', '2030-01-07 16:45+05:30');
select pg_temp.ok('rows made in SQL belong to the only user', (select user_id = :A and created_by = 'assistant' from fathom.blocks));
select pg_temp.fails('SQL cannot plan over lunch', $$insert into fathom.blocks (start_at, end_at) values ('2030-01-07 12:30+05:30', '2030-01-07 13:15+05:30')$$, 'Lunch');
select pg_temp.fails('or move into dinner', $$select fathom.push_block('30000000-0000-0000-0000-000000000001', '2030-01-07 20:15+05:30')$$, 'Dinner');
insert into fathom.blocks (start_at, end_at, title) values ('2030-01-07 12:15+05:30', '2030-01-07 13:00+05:30', 'right up to lunch');
select pg_temp.ok('touching a meal is fine', count(*) = 2) from fathom.blocks;

-- pushes and moves
select fathom.push_block('30000000-0000-0000-0000-000000000001', '2030-01-07 17:00+05:30') \g /dev/null
select fathom.move_block('30000000-0000-0000-0000-000000000001', '2030-01-07 18:00+05:30') \g /dev/null
select fathom.push_block('30000000-0000-0000-0000-000000000001', '2030-01-07 17:30+05:30') \g /dev/null
select pg_temp.ok('only putting it off counts', push_count = (now() >= '2027-01-01 11:00+05:30')::int and end_at - start_at = interval '45 min') from fathom.blocks where id = '30000000-0000-0000-0000-000000000001';
select pg_temp.ok('every move is on record', array_agg(counted order by id) = array[now() >= '2027-01-01 11:00+05:30', false, false]) from fathom.block_moves;

-- no procrastinating: the same steps as Tests/DelayTests.swift
create function pg_temp.pushed(by int[], at timestamptz) returns int[] language plpgsql as $$
declare b fathom.blocks; m int;
begin
  select * into b from fathom.blocks where id = '30000000-0000-0000-0000-000000000001';
  b.push_count := 0; b.nudges := null; b.moves := 0; b.fine_m := 0;
  foreach m in array by loop b := fathom.put_off(b, b.start_at + make_interval(mins => m), at); end loop;
  return array[b.push_count, coalesce(b.nudges, 0), b.moves, b.fine_m];
end $$;
select pg_temp.ok('nothing counts before it begins', pg_temp.pushed('{120,5}', '2027-01-01 10:59+05:30') = '{0,0,0,0}');
select pg_temp.ok('an easy start', pg_temp.pushed('{10,10,10,5,5,60}', '2027-01-19 23:59+05:30') = '{3,3,1,40}');
select pg_temp.ok('then harder', pg_temp.pushed('{10,10,11,11}', '2027-01-20 00:00+05:30') = '{2,2,1,60}');
select pg_temp.ok('earlier is nothing', pg_temp.pushed('{-60,11}', '2027-01-05 09:00+05:30') = '{1,0,1,0}');
savepoint busy;
insert into fathom.blocks (external_id, title, start_at, end_at, status, done_at) values ('x1', 'a', '2027-01-05 07:00+05:30', '2027-01-05 07:30+05:30', 'done', '2027-01-05 07:30+05:30'), ('x2', 'b', '2027-01-05 07:30+05:30', '2027-01-05 08:00+05:30', 'done', '2027-01-05 08:00+05:30');
select pg_temp.ok('two chapters done earn another move', pg_temp.pushed('{60,60,60}', '2027-01-05 09:00+05:30') = '{3,0,2,20}');
select pg_temp.ok('but not the day after', pg_temp.pushed('{60,60}', '2027-01-06 09:00+05:30') = '{2,0,1,20}');
select pg_temp.ok('nor once it is harder', pg_temp.pushed('{60,60}', '2027-01-20 09:00+05:30') = '{2,0,1,60}');
update fathom.blocks set fine_m = 60, moves = 9 where id = '30000000-0000-0000-0000-000000000001';
insert into fathom.sessions (block_id, started_at, ended_at, focused_seconds, bonus_m, fine_m) values ('30000000-0000-0000-0000-000000000001', now(), now(), 900, -30, 30);
select pg_temp.ok('what is left can be looked up', moves_left = 0 and metres_owed = 30) from fathom.push_limits where id = '30000000-0000-0000-0000-000000000001';
rollback to busy;
select fathom.move_block('30000000-0000-0000-0000-000000000001', '2030-01-07 18:30+05:30') \g /dev/null
select pg_temp.ok('a change of plan never counts', moves <= 1 and fine_m = 0) from fathom.blocks where id = '30000000-0000-0000-0000-000000000001';

-- the phone
select (pg_temp.sync(:A, 0)->>'rev')::bigint as rev \gset
select pg_temp.ok('nothing new when nothing changed', pg_temp.sync(:A, :rev)->'rows'->'blocks' = '[]');
select pg_temp.sync(:A, :rev, '[{"table":"blocks","id":"30000000-0000-0000-0000-000000000001","fields":{"title":"Snell''s law","note":null,"user_id":"00000000-0000-0000-0000-00000000000b"}},
  {"table":"sessions","id":"40000000-0000-0000-0000-000000000001","fields":{"title":"Snell''s law","started_at":"2030-01-07T12:00:00Z","ended_at":"2030-01-07T12:45:00Z","focused_seconds":2700,"bonus_m":20,"stray_pushes":1,"dive_seconds":3600,"outcome":"done"}},
  {"table":"blocks","id":"30000000-0000-0000-0000-000000000009","fields":{"title":"no times"}},
  {"table":"users","id":"30000000-0000-0000-0000-000000000009","fields":{"x":1}}]') as r \gset
select pg_temp.ok('good changes land and bad ones come back', jsonb_array_length(:'r'::jsonb->'rejected') = 2 and jsonb_array_length(:'r'::jsonb->'rows'->'sessions') = 1);
select pg_temp.ok('the other columns are untouched', title = 'Snell''s law' and push_count = (now() >= '2027-01-01 11:00+05:30')::int and user_id = :A and updated_by = 'app') from fathom.blocks where id = '30000000-0000-0000-0000-000000000001';
select pg_temp.ok('how long the whole dive was is kept', dive_seconds = 3600) from fathom.sessions where id = '40000000-0000-0000-0000-000000000001';
select pg_temp.ok('the session log reads well', focused_minutes = 45 and metres = 200 and subject is null) from fathom.session_log;
select pg_temp.ok('progress adds up', metres_reached = 200 and planned_blocks = 2) from fathom.progress;

-- ticking off, deleting
update fathom.blocks set status = 'done' where title = 'right up to lunch';
select pg_temp.ok('done gets a time', done_at is not null) from fathom.blocks where title = 'right up to lunch';
delete from fathom.blocks where title = 'right up to lunch';
select pg_temp.ok('delete only hides', deleted_at is not null) from fathom.blocks where title = 'right up to lunch';
select pg_temp.ok('and the phone hears about it', exists (select 1 from jsonb_array_elements(pg_temp.sync(:A, :rev)->'rows'->'blocks') b where b->>'deleted_at' is not null));

-- open times
insert into fathom.calendar_events (external_id, title, start_at, end_at) values ('g1', 'School', '2030-01-08 09:00+05:30', '2030-01-08 15:00+05:30')
  on conflict (user_id, external_id) do update set title = excluded.title;
select pg_temp.ok('free time skips meals and events', string_agg(local_time, ' ' order by starts) = '07:00–08:00 15:00–20:00 21:00–23:00') from fathom.free_slots('2030-01-08', '2030-01-08');

-- meals that move, and what runs into them
select current_date + 3 as d \gset
select to_char(current_date + 3, 'YYYY-MM-DD') as ds \gset
insert into fathom.calendar_events (external_id, title, start_at, end_at) values
  ('c1', 'Geography test', (:'ds' || 'T13:15+05:30')::timestamptz, (:'ds' || 'T15:30+05:30')::timestamptz), ('c2', 'Breakfast with Gran', (:'ds' || 'T08:30+05:30')::timestamptz, (:'ds' || 'T10:00+05:30')::timestamptz);
select pg_temp.ok('only the test runs into a meal', count(*) = 1 and min(meal) = 'Lunch' and min(title) = 'Geography test') from fathom.clashes;
insert into fathom.blocks (external_id, title, start_at, end_at) values ('b1', 'Revision', (:'ds' || 'T20:30+05:30')::timestamptz, (:'ds' || 'T21:15+05:30')::timestamptz)
  on conflict (user_id, external_id) do update set title = excluded.title;
select pg_temp.ok('study copied from the calendar may land on a meal, and shows up', count(*) = 1) from fathom.clashes where meal = 'Dinner' and kind = 'block';
select pg_temp.ok('a meal moves for one day', fathom.set_meal('lunch', '12:15', '13:00', :'d') like 'Lunch is 12:15–13:00 on %' and fathom.set_meal('Dinner', '19:30', '20:15', :'d') not like '%Still%');
select pg_temp.ok('and nothing clashes any more', count(*) = 0) from fathom.clashes;
select pg_temp.ok('other days keep their times', string_agg(local_time, ' ' order by starts) = '08:00–09:00 13:00–14:00 20:00–21:00') from fathom.meals_on(:A, current_date + 4);
select pg_temp.ok('free time follows the moved meal', bool_or(local_time = '10:00–12:15')) from fathom.free_slots(:'d', :'d');
select pg_temp.ok('for good, and it says what is in the way', fathom.set_meal('Breakfast', '09:00', '09:45') = 'Breakfast is 09:00–09:45 every day.');
select pg_temp.fails('nonsense times are refused', $$select fathom.set_meal('Lunch', '1pm', '2pm')$$, 'like 13:00');
select pg_temp.fails('and half a time', $$select fathom.set_meal('Lunch', '13:00', null)$$, 'both times');
select fathom.set_meal('Breakfast', '08:00', '09:00') \g /dev/null
select fathom.set_meal('Lunch', '13:00', '14:00', :'d') \g /dev/null

-- asking for something
select pg_temp.sync(:A, :rev, '[{"table":"requests","id":"50000000-0000-0000-0000-000000000001","fields":{"message":"Lunch clashes with the test. Please move lunch.","wish":"move_meal","meal":"Lunch","day":"2030-01-08"}}]') as r \gset
select pg_temp.ok('a request arrives', jsonb_array_length(:'r'::jsonb->'rejected') = 0 and (select count(*) = 1 and min(wish) = 'move_meal' from fathom.inbox));
select fathom.answer('50000000-0000-0000-0000-000000000001', 'Lunch is at 12:15 that day.') \g /dev/null
select pg_temp.ok('answering empties the inbox', count(*) = 0) from fathom.inbox;
select pg_temp.ok('and the phone hears the answer', exists (select 1 from jsonb_array_elements(pg_temp.sync(:A, :rev)->'rows'->'requests') q where q->>'reply' = 'Lunch is at 12:15 that day.' and q->>'status' = 'done'));
select pg_temp.fails('a signed-in app cannot call the assistant''s functions', $q$do $x$ begin set local role authenticated; perform fathom.set_meal('Lunch', '12:00', '13:00'); end $x$$q$, 'permission denied');
reset role;

-- going over finished chapters again
insert into fathom.chapters (id, subject_id, number, title, done_at, effort, revised_at, gap_days, revise_minutes) values
  ('20000000-0000-0000-0000-000000000011', '10000000-0000-0000-0000-000000000001', 1, 'Force', now() - interval '9 days', 'hard', now() - interval '3 days', 2, 40),
  ('20000000-0000-0000-0000-000000000012', '10000000-0000-0000-0000-000000000001', 2, 'Machines', now() - interval '5 days', 'medium', now() - interval '5 days', 4, 25),
  ('20000000-0000-0000-0000-000000000013', '10000000-0000-0000-0000-000000000001', 3, 'Lenses', now() - interval '6 days', null, null, null, null),
  ('20000000-0000-0000-0000-000000000014', '10000000-0000-0000-0000-000000000001', 5, 'Spectrum', now(), 'easy', now(), 7, 15);
select pg_temp.ok('what is due, hardest first', string_agg(chapter || ' ' || minutes, ', ') = 'Force 40, Lenses 25, Machines 25') from (select * from fathom.revisions where state = 'due') r;
select pg_temp.ok('the rest are waiting', string_agg(chapter, ', ') = 'Spectrum') from fathom.revisions where state = 'waiting';
select pg_temp.ok('a revision goes into the plan at its own length', fathom.plan_revision('20000000-0000-0000-0000-000000000011', (:'ds' || 'T17:00+05:30')::timestamptz) like 'Force is planned for %17:00–17:40.');
select pg_temp.ok('and says so', planned is not null) from fathom.revisions where chapter = 'Force';
select pg_temp.sync(:A, :rev, '[{"table":"requests","id":"50000000-0000-0000-0000-000000000002","fields":{"message":"Please plan when I go over these again.","wish":"plan_revision","item_ids":["20000000-0000-0000-0000-000000000011","20000000-0000-0000-0000-000000000014"]}},
  {"table":"requests","id":"50000000-0000-0000-0000-000000000003","fields":{"message":"?","wish":"something_else"}}]') as r \gset
select pg_temp.ok('asking for a revision plan arrives, and only a wish it knows', jsonb_array_length(:'r'::jsonb->'rejected') = 1 and (select count(*) = 1 from fathom.inbox));
select pg_temp.ok('with how hard, when, and what is planned already', message like E'Please plan when I go over these again.\n%Force (Physics), hard, due %, 40 min, already planned for %Spectrum (Physics), easy, due %, 15 min, chapter_id 20000000-0000-0000-0000-000000000014%')
from fathom.inbox where wish = 'plan_revision';
select fathom.answer('50000000-0000-0000-0000-000000000002', 'Spectrum is on Friday at 17:00.') \g /dev/null
select pg_temp.fails('not twice', $$select fathom.plan_revision('20000000-0000-0000-0000-000000000011', now() + interval '5 days')$$, 'already planned');
select pg_temp.fails('not before it is due', $$select fathom.plan_revision('20000000-0000-0000-0000-000000000014', now() + interval '1 day')$$, 'due until');
select pg_temp.fails('not on top of something', format($$select fathom.plan_revision('20000000-0000-0000-0000-000000000012', %L)$$, :'ds' || 'T17:30+05:30'), 'overlaps');
select pg_temp.fails('not over a meal', format($$select fathom.plan_revision('20000000-0000-0000-0000-000000000012', %L)$$, :'ds' || 'T08:30+05:30'), 'Breakfast');
select fathom.plan_revision('20000000-0000-0000-0000-000000000012', (:'ds' || 'T18:00+05:30')::timestamptz) \g /dev/null
select pg_temp.fails('and not a third in a day', format($$select fathom.plan_revision('20000000-0000-0000-0000-000000000013', %L)$$, :'ds' || 'T19:00+05:30'), 'two is plenty');
update fathom.blocks set status = 'let_go' where chapter_id = '20000000-0000-0000-0000-000000000012';
select pg_temp.fails('one taken out of the plan is not put straight back', format($$select fathom.plan_revision('20000000-0000-0000-0000-000000000012', %L)$$, :'ds' || 'T18:00+05:30'), 'took Machines out');
-- which chapters a block is for
insert into fathom.chapters (id, subject_id, number, title) values
  ('20000000-0000-0000-0000-000000000021', '10000000-0000-0000-0000-000000000001', 21, 'Work, Power and Energy'),
  ('20000000-0000-0000-0000-000000000022', '10000000-0000-0000-0000-000000000001', 22, 'Current Electricity'),
  ('20000000-0000-0000-0000-000000000023', '10000000-0000-0000-0000-000000000001', 23, 'Static Electricity');
insert into fathom.blocks (id, external_id, subject_id, title, start_at, end_at) values
  ('30000000-0000-0000-0000-000000000021', 'b2', '10000000-0000-0000-0000-000000000001', 'Physics revision', (:'ds' || 'T10:00+05:30')::timestamptz + interval '1 day', (:'ds' || 'T10:45+05:30')::timestamptz + interval '1 day');
select pg_temp.ok('a block nobody named chapters for says so', chapter is null and title = 'Physics revision') from fathom.agenda where id = '30000000-0000-0000-0000-000000000021';
select pg_temp.fails('several chapters in one block are refused', $$select fathom.set_chapters('30000000-0000-0000-0000-000000000021', 'Lenses, Ch 22')$$, 'One chapter to a block');
select pg_temp.fails('in a new one too', $$insert into fathom.blocks (subject_id, chapter_ids, start_at, end_at) values ('10000000-0000-0000-0000-000000000001', '{20000000-0000-0000-0000-000000000022,20000000-0000-0000-0000-000000000023}', now() + interval '20 days', now() + interval '20 days 45 minutes')$$, 'One chapter to a block|stays free');
select pg_temp.ok('split by name, with commas in and between them', array_agg(chapter order by starts) = array['Lenses', 'Work, Power and Energy', 'Current Electricity'] and min(ends - starts) = interval '15 minutes' and max(ends) - min(starts) = interval '45 minutes')
  from fathom.split_block('30000000-0000-0000-0000-000000000021', 'lenses, Work, Power and Energy, Ch 22');
select pg_temp.ok('the plan lists the first', chapter = 'Lenses' and title = 'Lenses') from fathom.agenda where id = '30000000-0000-0000-0000-000000000021';
select pg_temp.ok('which is still the one from the calendar', external_id = 'b2' and chapter_id = '20000000-0000-0000-0000-000000000013') from fathom.blocks where id = '30000000-0000-0000-0000-000000000021';
select pg_temp.ok('so that one is planned already', planned is not null) from fathom.revisions where chapter = 'Lenses';
delete from fathom.blocks where chapter_id in ('20000000-0000-0000-0000-000000000021', '20000000-0000-0000-0000-000000000022');
select pg_temp.ok('part of a name will do', fathom.set_chapters('30000000-0000-0000-0000-000000000021', 'Static') = 'Static Electricity');
select pg_temp.fails('unless two have it', $$select fathom.set_chapters('30000000-0000-0000-0000-000000000021', 'Electricity')$$, 'More than one');
select pg_temp.fails('and a made-up one is refused', $$select fathom.set_chapters('30000000-0000-0000-0000-000000000021', 'Lenses, Alchemy')$$, 'No chapter called "Alchemy"');
select pg_temp.ok('which changes nothing', chapter like 'Static%') from fathom.agenda where id = '30000000-0000-0000-0000-000000000021';
select pg_temp.sync(:A, 0, '[{"table":"blocks","id":"30000000-0000-0000-0000-000000000021","fields":{"chapter_ids":["20000000-0000-0000-0000-000000000022","20000000-0000-0000-0000-000000000013"],"chapter_id":"20000000-0000-0000-0000-000000000022"}}]') as r \gset
select pg_temp.ok('the phone can choose them', jsonb_array_length(:'r'::jsonb->'rejected') = 0 and chapter = 'Current Electricity, Lenses') from fathom.agenda where id = '30000000-0000-0000-0000-000000000021';
select pg_temp.sync(:A, 0, '[{"table":"blocks","id":"30000000-0000-0000-0000-000000000021","fields":{"chapter_id":"20000000-0000-0000-0000-000000000023"}}]') \g /dev/null
select pg_temp.ok('and an older app that knows about one still works', chapter_ids = '{20000000-0000-0000-0000-000000000023}') from fathom.blocks where id = '30000000-0000-0000-0000-000000000021';
select pg_temp.ok('or none', fathom.set_chapters('30000000-0000-0000-0000-000000000021', '') = 'No chapters');
select pg_temp.ok('really none', chapter_id is null and chapter_ids = '{}') from fathom.blocks where id = '30000000-0000-0000-0000-000000000021';
select pg_temp.ok('one chapter fills in the list', chapter_ids = array[chapter_id]) from fathom.blocks where id = '30000000-0000-0000-0000-000000000001';
select pg_temp.fails('a signed-in app cannot name chapters in SQL', $q$do $x$ begin set local role authenticated; perform fathom.set_chapters('30000000-0000-0000-0000-000000000021', '1'); end $x$$q$, 'permission denied');
reset role;

-- what wasn't done
-- (from the calendar, so it's let in whatever the time is now)
insert into fathom.blocks (id, external_id, subject_id, start_at, end_at) values ('30000000-0000-0000-0000-000000000031', 'b31', '10000000-0000-0000-0000-000000000001', now() - interval '2 days', now() - interval '2 days' + interval '1 second');
select pg_temp.sync(:A, 0, '[{"table":"blocks","id":"30000000-0000-0000-0000-000000000031","fields":{"chapter_ids":["20000000-0000-0000-0000-000000000021","20000000-0000-0000-0000-000000000022","20000000-0000-0000-0000-000000000023"]}}]') \g /dev/null
select pg_temp.ok('it is pulled out chapter by chapter', count(*) = 3) from fathom.leftovers where block_id = '30000000-0000-0000-0000-000000000031';
select pg_temp.fails('and never planned in the past', $$select fathom.replan('30000000-0000-0000-0000-000000000031', '20000000-0000-0000-0000-000000000022', now() - interval '1 hour')$$, 'has gone');
select starts as slot from fathom.free_slots(current_date + 12, current_date + 12, 30) limit 1 \gset
select pg_temp.ok('one gets a time of its own', fathom.replan('30000000-0000-0000-0000-000000000031', '20000000-0000-0000-0000-000000000022', :'slot', 30) like 'Current Electricity is planned for%');
select pg_temp.fails('and nothing goes on top of it', format($$select fathom.replan('30000000-0000-0000-0000-000000000031', '20000000-0000-0000-0000-000000000021', %L)$$, :'slot'), 'overlaps Current Electricity');
select pg_temp.ok('which counts as put off', push_count = (now() >= '2027-01-01 11:00+05:30')::int and cardinality(chapter_ids) = 1 and end_at - start_at = interval '30 minutes') from fathom.blocks where start_at = :'slot' and deleted_at is null;
select pg_temp.ok('the others are still waiting', array_agg(chapter order by chapter) = array['Static Electricity', 'Work, Power and Energy']) from fathom.leftovers where block_id = '30000000-0000-0000-0000-000000000031';
insert into fathom.blocks (subject_id, chapter_id, start_at, end_at, status) values ('10000000-0000-0000-0000-000000000001', '20000000-0000-0000-0000-000000000023', now() - interval '1 day', now() - interval '23 hours', 'done');
select pg_temp.ok('until they are done some other way', array_agg(chapter) = array['Work, Power and Energy']) from fathom.leftovers where block_id = '30000000-0000-0000-0000-000000000031';
select fathom.replan('30000000-0000-0000-0000-000000000031', '20000000-0000-0000-0000-000000000021', :'slot'::timestamptz + interval '1 day') \g /dev/null
select pg_temp.ok('and then there are none', count(*) = 0) from fathom.leftovers where chapter_id in ('20000000-0000-0000-0000-000000000021', '20000000-0000-0000-0000-000000000022', '20000000-0000-0000-0000-000000000023');
delete from fathom.blocks where id = '30000000-0000-0000-0000-000000000031' or start_at in (:'slot', :'slot'::timestamptz + interval '1 day') or chapter_id = '20000000-0000-0000-0000-000000000023' and status = 'done';
select pg_temp.sync(:A, :rev, '[{"table":"chapters","id":"20000000-0000-0000-0000-000000000001","fields":{"done_at":"2030-01-07T12:00:00Z","effort":"hard","revised_at":"2030-01-07T12:00:00Z","gap_days":2,"revise_minutes":40}},
  {"table":"chapters","id":"20000000-0000-0000-0000-000000000014","fields":{"done_at":null,"effort":null,"revised_at":null,"gap_days":null,"revise_minutes":null}},
  {"table":"chapters","id":"20000000-0000-0000-0000-000000000013","fields":{"effort":"impossible"}}]') as r \gset
select pg_temp.ok('the phone says how hard it was, and takes it back', jsonb_array_length(:'r'::jsonb->'rejected') = 1 and exists (select 1 from jsonb_array_elements(:'r'::jsonb->'rows'->'chapters') c where c->>'effort' = 'hard' and (c->>'gap_days')::int = 2 and c->>'title' = 'Refraction'));
select pg_temp.ok('and that one stops coming back', not exists (select 1 from fathom.revisions where chapter = 'Spectrum'));
select pg_temp.fails('a signed-in app cannot plan revisions in SQL', $q$do $x$ begin set local role authenticated; perform fathom.plan_revision('20000000-0000-0000-0000-000000000013', now()); end $x$$q$, 'permission denied');
reset role;

-- revision that knows about tests
create function pg_temp.due(what text) returns text language sql as $$ select (due - (now() at time zone 'Asia/Kolkata')::date) || ' ' || state from fathom.revisions where chapter = what $$;
insert into fathom.chapters (id, subject_id, number, title, done_at, effort, gap_days, revise_minutes) values
  ('20000000-0000-0000-0000-000000000031', '10000000-0000-0000-0000-000000000001', 31, 'Sound', now(), 'easy', 7, 15),
  ('20000000-0000-0000-0000-000000000032', '10000000-0000-0000-0000-000000000001', 32, 'Heat', now(), 'hard', 12, 40);
select pg_temp.ok('no test, so its own time', pg_temp.due('Sound') = '7 waiting' and pg_temp.due('Heat') = '12 waiting');
insert into fathom.tests (id, title, held_at, chapter_ids) values
  ('90000000-0000-0000-0000-000000000001', 'Heat and sound', now() + interval '6 days', '{20000000-0000-0000-0000-000000000031,20000000-0000-0000-0000-000000000032}');
select pg_temp.ok('nothing comes back after its test', due is null and state = 'over') from fathom.revisions where chapter = 'Sound';
select pg_temp.ok('and a hard one comes back three days before', pg_temp.due('Heat') = '3 waiting');
select pg_temp.fails('it cannot be planned for after the test', $$select fathom.plan_revision('20000000-0000-0000-0000-000000000032', now() + interval '8 days')$$, 'has to come before');
select pg_temp.fails('nor one that is not coming back', $$select fathom.plan_revision('20000000-0000-0000-0000-000000000031', now() + interval '1 day')$$, 'isn''t coming back');
update fathom.chapters set skipped_at = now() + interval '4 days' where title = 'Heat';
select pg_temp.ok('said not today that close to it, so no', pg_temp.due('Heat') is null);
update fathom.chapters set skipped_at = null where title = 'Heat';
insert into fathom.tests (id, title, held_at, chapter_ids) values ('90000000-0000-0000-0000-000000000002', 'Finals', now() + interval '30 days', '{20000000-0000-0000-0000-000000000031}');
select pg_temp.ok('unless there is another one', pg_temp.due('Sound') = '7 waiting');
update fathom.tests set done_at = now() where title in ('Heat and sound', 'Finals');
update fathom.chapters set done_at = now() - interval '1 day' where title in ('Heat', 'Sound');
select pg_temp.ok('once they are over it rests', pg_temp.due('Sound') is null);
update fathom.chapters set revised_at = now(), effort = 'hard', gap_days = 2 where title = 'Sound';
select pg_temp.ok('but what went badly comes back', pg_temp.due('Sound') = '2 waiting');
insert into fathom.requests (id, message, wish, item_ids) values ('50000000-0000-0000-0000-000000000009', 'Plan it.', 'plan_revision', '{20000000-0000-0000-0000-000000000032}');
select pg_temp.ok('the inbox can still say so', message like '%Heat (Physics), hard, no test left to plan it for, 40 min%') from fathom.inbox where id = '50000000-0000-0000-0000-000000000009';
delete from fathom.requests where id = '50000000-0000-0000-0000-000000000009';

-- one they don't know
select pg_temp.sync(:A, 0, '[{"table":"chapters","id":"20000000-0000-0000-0000-000000000031","fields":{"effort":"dont_know","gap_days":0,"revise_minutes":45}}]') as r \gset
select pg_temp.ok('one they don''t know is due the same day', jsonb_array_length(:'r'::jsonb->'rejected') = 0 and pg_temp.due('Sound') = '0 due');
update fathom.chapters set effort = 'hard', gap_days = 2, revise_minutes = 40 where title = 'Sound';

-- scores, and when dives go best
select pg_temp.sync(:A, 0, '[{"table":"sessions","id":"40000000-0000-0000-0000-000000000031","fields":{"title":"Past paper","test_id":"90000000-0000-0000-0000-000000000001","started_at":"2029-12-01T03:30:00Z","ended_at":"2029-12-01T05:30:00Z","focused_seconds":7200,"planned_minutes":120,"score":64.5,"out_of":80}},
  {"table":"tests","id":"90000000-0000-0000-0000-000000000001","fields":{"minutes":120,"score":70,"out_of":80,"debriefed_at":"2029-12-02T03:30:00Z"}}]') as r \gset
select pg_temp.ok('a past paper and a score travel', jsonb_array_length(:'r'::jsonb->'rejected') = 0 and (select string_agg(kind || ' ' || percent, ', ' order by kind) from fathom.scores) = 'paper 81, test 88');
update fathom.sessions set deleted_at = now() where id = '40000000-0000-0000-0000-000000000031';
create temp table times on commit drop as select part, dives, clean from fathom.focus_times;
insert into fathom.sessions (id, title, started_at, ended_at, focused_seconds, planned_minutes, drift_count)
select ('41000000-0000-0000-0000-00000000000' || n)::uuid, 'x', t, t, f, 45, d from (values
  (1, 5, 2700, 0), (2, 11, 2500, 0), (3, 20, 2700, 1), (4, 21, 900, 0), (5, 4, 2700, 0)) v(n, h, f, d),
  lateral (select ((current_date - 2) + make_interval(hours => v.h, mins => 30)) at time zone 'Asia/Kolkata' as t) x;
select pg_temp.ok('dives are counted by the time of day', string_agg(f.part || ' ' || (f.clean - t.clean) || '/' || (f.dives - t.dives), ', ' order by f.part) = 'afternoon 0/0, evening 0/1, morning 2/2, night 1/2')
from fathom.focus_times f join times t using (part);
delete from fathom.sessions where title = 'x';
update fathom.sessions set focused_seconds = 0 where title = 'x';

-- the widget
create function pg_temp.new_key(who text) returns text language plpgsql as $$
declare r text;
begin
  perform set_config('request.jwt.claim.sub', who, true);
  set local role authenticated;
  r := public.fathom_new_widget_key();
  reset role;
  perform set_config('request.jwt.claim.sub', '', true);
  return r;
end $$;
select pg_temp.new_key(:A) as key1 \gset
select pg_temp.new_key(:A) as key2 \gset
set local role anon;
select public.fathom_widget(:'key1') as w1, public.fathom_widget(:'key2') as w2, public.fathom_widget(null) as w3 \gset
select pg_temp.fails('the widget role still sees no tables', 'select * from fathom.widget_keys', 'permission denied');
select pg_temp.fails('and cannot make keys', 'select public.fathom_new_widget_key()', 'permission denied');
reset role;
select pg_temp.ok('a replaced key stops working', not (:'w1'::jsonb->>'ok')::boolean and not (:'w3'::jsonb->>'ok')::boolean);
select pg_temp.ok('the new one shows the sea', (:'w2'::jsonb->>'reached')::int = 200 and jsonb_array_length(:'w2'::jsonb->'week') = 7);
select pg_temp.ok('with what is due and not planned', jsonb_array_length(:'w2'::jsonb->'revisions') = (select count(*) from fathom.revisions where state = 'due' and planned is null) and :'w2'::jsonb->'revisions'->0->>'title' = 'Lenses' and :'w2'::jsonb->'revisions' @> '[{"title":"Machines","minutes":25}]');
select pg_temp.ok('and no more than it draws', not :'w2' ~ :A);
select pg_temp.ok('only a hash of the key is kept', not exists (select 1 from fathom.widget_keys where key_hash = :'key2'));

-- rewards
select (pg_temp.sync(:A, 0)->>'rev')::bigint as rev \gset
select pg_temp.sync(:A, :rev, '[{"table":"rewards","id":"60000000-0000-0000-0000-000000000001","fields":{"title":"Fries","size":"super_intense","idea":"snack"}},
  {"table":"prizes","id":"70000000-0000-0000-0000-000000000001","fields":{"mark":1,"title":"Fries","size":"nice","session_id":"40000000-0000-0000-0000-000000000001","won_at":"2030-01-07T12:45:00Z"}}]') as r \gset
select pg_temp.ok('a reward and a prize travel', jsonb_array_length(:'r'::jsonb->'rejected') = 0 and :'r'::jsonb->'rows'->'rewards'->0->>'size' = 'super_intense' and :'r'::jsonb->'rows'->'prizes'->0->>'mark' = '1');
select pg_temp.ok('one chest is given once, whichever phone asks', jsonb_array_length(pg_temp.sync(:A, 0, '[{"table":"prizes","id":"70000000-0000-0000-0000-000000000002","fields":{"mark":1,"title":"Again","size":"nice"}}]')->'rejected') = 1);
select pg_temp.sync(:A, 0, '[{"table":"rewards","id":"60000000-0000-0000-0000-000000000001","fields":{"title":"Chips"}},{"table":"prizes","id":"70000000-0000-0000-0000-000000000001","fields":{"used_at":"2030-01-08T12:00:00Z"}}]') \g /dev/null
select pg_temp.ok('changing the list never changes what was won', (select title from fathom.prizes) = 'Fries' and (select title from fathom.rewards) = 'Chips');
insert into fathom.rewards (title, size) values ('An afternoon at the beach', 'intense');
select pg_temp.ok('the assistant can add one', count(*) = 2 and bool_and(user_id = :A)) from fathom.rewards;
select pg_temp.fails('in one of the four sizes', $$insert into fathom.rewards (title, size) values ('A yacht', 'huge')$$, 'size');
delete from fathom.rewards where title = 'An afternoon at the beach';
select pg_temp.ok('deleting one only hides it', deleted_at is not null) from fathom.rewards where title = 'An afternoon at the beach';

-- saved breaks
select (pg_temp.sync(:A, 0)->>'rev')::bigint as rev \gset
select pg_temp.sync(:A, :rev, '[{"table":"air","id":"80000000-0000-0000-0000-000000000001","fields":{"minutes":10,"at":"2030-01-07T12:45:00Z"}},
  {"table":"air","id":"80000000-0000-0000-0000-000000000002","fields":{"minutes":-10,"at":"2030-01-07T15:00:00Z"}}]') as r \gset
select pg_temp.ok('a saved break travels', jsonb_array_length(:'r'::jsonb->'rejected') = 0 and :'r'::jsonb->'rows'->'air'->0->>'minutes' = '10');
select pg_temp.sync(:A, 0, '[{"table":"air","id":"80000000-0000-0000-0000-000000000002","fields":{"minutes":-4}}]') \g /dev/null
select pg_temp.ok('ending one early puts the rest back', sum(minutes) = 6 and count(*) = 2) from fathom.air;
select pg_temp.sync(:A, 0, '[{"table":"air","id":"80000000-0000-0000-0000-000000000003","fields":{"minutes":0,"at":"2030-01-07T16:00:00Z","kind":"excused","reason":"family"}}]') as r \gset
select pg_temp.ok('why air went travels', jsonb_array_length(:'r'::jsonb->'rejected') = 0 and (select kind || ' ' || reason from fathom.air where id = '80000000-0000-0000-0000-000000000003') = 'excused family');
select pg_temp.ok('for a reason there is', jsonb_array_length(pg_temp.sync(:A, 0, '[{"table":"air","id":"80000000-0000-0000-0000-000000000003","fields":{"kind":"bored"}}]')->'rejected') = 1);
select pg_temp.ok('and rewards still travel', jsonb_array_length(pg_temp.sync(:A, 0)->'rows'->'prizes') = 1);

-- notes to yourself, and things found
select pg_temp.sync(:A, 0, '[{"table":"notes","id":"90000000-0000-0000-0000-000000000001","fields":{"kind":"thought","text":"reply to Sam","at":"2030-01-07T12:30:00Z"}},
  {"table":"notes","id":"90000000-0000-0000-0000-000000000002","fields":{"kind":"bottle","text":"start at question 7","at":"2030-01-07T12:46:00Z"}},
  {"table":"finds","id":"a0000000-0000-0000-0000-000000000001","fields":{"kind":"treasure","key":"compass","at":"2030-01-07T13:00:00Z"}},
  {"table":"finds","id":"a0000000-0000-0000-0000-000000000002","fields":{"kind":"keepsake","key":"bell","test_id":"b0000000-0000-0000-0000-000000000001","at":"2030-01-07T13:00:00Z"}}]') as r \gset
select pg_temp.ok('notes and finds travel', jsonb_array_length(:'r'::jsonb->'rejected') = 0 and jsonb_array_length(:'r'::jsonb->'rows'->'notes') = 2 and jsonb_array_length(:'r'::jsonb->'rows'->'finds') = 2);
select pg_temp.ok('a treasure is found once, whichever phone finds it', jsonb_array_length(pg_temp.sync(:A, 0, '[{"table":"finds","id":"a0000000-0000-0000-0000-000000000003","fields":{"kind":"treasure","key":"compass"}}]')->'rejected') = 1);
select pg_temp.ok('and a wreck gives up one keepsake', jsonb_array_length(pg_temp.sync(:A, 0, '[{"table":"finds","id":"a0000000-0000-0000-0000-000000000004","fields":{"kind":"keepsake","key":"wheel","test_id":"b0000000-0000-0000-0000-000000000001"}}]')->'rejected') = 1);
select pg_temp.ok('the same keepsake can come from another', jsonb_array_length(pg_temp.sync(:A, 0, '[{"table":"finds","id":"a0000000-0000-0000-0000-000000000005","fields":{"kind":"keepsake","key":"bell","test_id":"b0000000-0000-0000-0000-000000000002"}}]')->'rejected') = 0);
select pg_temp.sync(:A, 0, '[{"table":"prizes","id":"70000000-0000-0000-0000-000000000001","fields":{"other":"A nap"}},{"table":"settings","id":"00000000-0000-0000-0000-000000000001","fields":{"pack":["Pens","Water"]}}]') as r \gset
select pg_temp.ok('a mystery chest keeps both, and the packing list travels', jsonb_array_length(:'r'::jsonb->'rejected') = 0 and (select other from fathom.prizes where mark = 1) = 'A nap' and (select pack from fathom.settings where user_id = :A) = array['Pens', 'Water']);

-- the shop
select pg_temp.sync(:A, 0, '[{"table":"purchases","id":"c0000000-0000-0000-0000-000000000001","fields":{"key":"beanie","price":15,"at":"2030-01-07T13:00:00Z"}},
  {"table":"settings","id":"00000000-0000-0000-0000-000000000001","fields":{"look":{"hat":"beanie"}}}]') as r \gset
select pg_temp.ok('what was bought and what is worn travel', jsonb_array_length(:'r'::jsonb->'rejected') = 0 and :'r'::jsonb->'rows'->'purchases'->0->>'key' = 'beanie' and :'r'::jsonb->'rows'->'purchases'->0->>'price' = '15'
  and :'r'::jsonb->'rows'->'settings'->0->'look' = '{"hat": "beanie"}' and :'r'::jsonb->'rows'->'settings'->0->'pack' = '["Pens", "Water"]');
select pg_temp.ok('the same thing is only bought once, whichever phone pays', jsonb_array_length(pg_temp.sync(:A, 0, '[{"table":"purchases","id":"c0000000-0000-0000-0000-000000000002","fields":{"key":"beanie","price":15}}]')->'rejected') = 1);
select pg_temp.ok('nothing costs less than nothing', jsonb_array_length(pg_temp.sync(:A, 0, '[{"table":"purchases","id":"c0000000-0000-0000-0000-000000000003","fields":{"key":"cape","price":-70}}]')->'rejected') = 1);
select pg_temp.ok('a look has to be slots and keys', jsonb_array_length(pg_temp.sync(:A, 0, '[{"table":"settings","id":"00000000-0000-0000-0000-000000000001","fields":{"look":["beanie"]}}]')->'rejected') = 1 and (select look from fathom.settings where user_id = :A) = '{"hat": "beanie"}');
select pg_temp.sync(:A, 0, '[{"table":"purchases","id":"c0000000-0000-0000-0000-000000000001","fields":{"deleted_at":"2030-01-08T13:00:00Z"}},{"table":"settings","id":"00000000-0000-0000-0000-000000000001","fields":{"look":null}}]') \g /dev/null
select pg_temp.ok('it can all be taken off', look is null) from fathom.settings where user_id = :A;
select pg_temp.ok('and what was given back can be bought again', jsonb_array_length(pg_temp.sync(:A, 0, '[{"table":"purchases","id":"c0000000-0000-0000-0000-000000000004","fields":{"key":"beanie","price":15}}]')->'rejected') = 0);

-- somebody else
select pg_temp.ok('nor what they bought', pg_temp.sync(:B, 0)->'rows'->'purchases' = '[]');
select pg_temp.ok('nor their notes or finds', pg_temp.sync(:B, 0)->'rows'->'notes' = '[]' and pg_temp.sync(:B, 0)->'rows'->'finds' = '[]');
select pg_temp.ok('nor their saved breaks', pg_temp.sync(:B, 0)->'rows'->'air' = '[]');
select pg_temp.ok('nor their rewards', pg_temp.sync(:B, 0)->'rows'->'prizes' = '[]' and pg_temp.sync(:B, 0)->'rows'->'rewards' = '[]');
select pg_temp.ok('a second person sees none of it', pg_temp.sync(:B, 0)->'rows'->'blocks' = '[]');
select pg_temp.ok('and cannot change it', jsonb_array_length(pg_temp.sync(:B, 0, '[{"table":"blocks","id":"30000000-0000-0000-0000-000000000001","fields":{"title":"hacked","start_at":"2030-01-07T12:00:00Z","end_at":"2030-01-07T12:45:00Z"}}]')->'rejected') = 1);
select pg_temp.ok('really', title = 'Snell''s law') from fathom.blocks where id = '30000000-0000-0000-0000-000000000001';
select pg_temp.fails('with two people, SQL must say whose', $$insert into fathom.subjects (name) values ('Art')$$, 'user_id');
set local role anon;
select pg_temp.fails('the publishable key alone gets nothing', 'select * from fathom.blocks', 'permission denied');
select pg_temp.fails('not even the sync function', 'select public.fathom_sync()', 'permission denied');
reset role;
select pg_temp.ok('row-level security is on everywhere', bool_and(relrowsecurity)) from pg_class where relnamespace = 'fathom'::regnamespace and relkind = 'r';
delete from auth.users where id = :A;
select pg_temp.ok('deleting the account deletes everything', (select count(*) from fathom.blocks) + (select count(*) from fathom.sessions) = 0);
rollback;
