-- Fathom's tables, in their own private schema beside the other apps in this project. Safe to run again.
--
-- The app never touches the tables directly: it calls one function, public.fathom_sync, as the signed-in person.
-- Row-level security is on for every table, so that person only ever sees and changes their own rows.
-- The assistant works in SQL (service role); see README.md for how.

create schema if not exists fathom;
revoke all on schema fathom from public, anon;
grant usage on schema fathom to authenticated, service_role;
create sequence if not exists fathom.rev_seq;

-- ── Tables ───────────────────────────────────────────────────────────────────────────────────────────────────

create table if not exists fathom.settings (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references auth.users on delete cascade,
  timezone text not null default 'Asia/Kolkata',
  focus_minutes int not null default 45 check (focus_minutes between 5 and 180),
  break_minutes int not null default 10 check (break_minutes between 1 and 60),
  meals jsonb not null default '[{"name":"Breakfast","start":"08:00","end":"09:00"},{"name":"Lunch","start":"13:00","end":"14:00"},{"name":"Dinner","start":"20:00","end":"21:00"}]'
    check (jsonb_typeof(meals) = 'array'),
  day_start text not null default '07:00' check (day_start ~ '^\d{2}:\d{2}$'),
  day_end text not null default '23:00' check (day_end ~ '^\d{2}:\d{2}$')
);

-- Whose rows new ones are: the signed-in person, or for the assistant the only person using Fathom.
create or replace function fathom.owner() returns uuid
language sql stable security definer set search_path = '' as $$
  select coalesce(auth.uid(), (select case when count(*) = 1 then min(user_id::text)::uuid end from fathom.settings));
$$;

create table if not exists fathom.subjects (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default fathom.owner() references auth.users on delete cascade,
  name text not null,
  color text not null default '#7FD6FF' check (color ~ '^#[0-9A-Fa-f]{6}$'),
  sort int not null default 0
);

create table if not exists fathom.chapters (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default fathom.owner() references auth.users on delete cascade,
  subject_id uuid not null references fathom.subjects on delete cascade,
  number int,
  title text not null default '',
  sort int not null default 0,
  done_at timestamptz
);

create table if not exists fathom.tests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default fathom.owner() references auth.users on delete cascade,
  subject_id uuid references fathom.subjects on delete set null,
  title text not null,
  held_at timestamptz not null,
  chapter_ids uuid[] not null default '{}',
  note text,
  done_at timestamptz
);

create table if not exists fathom.blocks (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default fathom.owner() references auth.users on delete cascade,
  subject_id uuid references fathom.subjects on delete set null,
  chapter_id uuid references fathom.chapters on delete set null,
  test_id uuid references fathom.tests on delete set null,
  title text not null default '',
  note text,
  start_at timestamptz not null,
  end_at timestamptz not null,
  status text not null default 'planned' check (status in ('planned', 'done', 'let_go')),
  push_count int not null default 0 check (push_count >= 0),
  pushed_at timestamptz,
  done_at timestamptz,
  check (end_at > start_at)
);

-- Every time a block's start changes, and who changed it.
create table if not exists fathom.block_moves (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users on delete cascade,
  block_id uuid not null references fathom.blocks on delete cascade,
  moved_at timestamptz not null default now(),
  moved_by text not null,
  from_start timestamptz not null,
  to_start timestamptz not null,
  counted boolean not null
);

create table if not exists fathom.sessions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default fathom.owner() references auth.users on delete cascade,
  block_id uuid references fathom.blocks on delete set null,
  subject_id uuid references fathom.subjects on delete set null,
  chapter_id uuid references fathom.chapters on delete set null,
  title text not null default '',
  started_at timestamptz not null,
  ended_at timestamptz not null,
  focused_seconds int not null check (focused_seconds >= 0),
  planned_minutes int not null default 45,
  drift_count int not null default 0,
  drift_seconds int not null default 0,
  bonus_m int not null default 0,
  stray_pushes int not null default 0,
  outcome text check (outcome in ('done', 'more')),
  check (ended_at >= started_at)
);

create table if not exists fathom.calendar_events (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default fathom.owner() references auth.users on delete cascade,
  external_id text,
  title text not null default '',
  start_at timestamptz not null,
  end_at timestamptz not null,
  all_day boolean not null default false,
  unique (user_id, external_id),
  check (end_at >= start_at)
);

-- ── What every synced table has ──────────────────────────────────────────────────────────────────────────────

do $$
declare t text;
begin
  foreach t in array array['settings','subjects','chapters','tests','blocks','sessions','calendar_events'] loop
    execute format('alter table fathom.%I
      add column if not exists created_at timestamptz not null default now(),
      add column if not exists updated_at timestamptz not null default now(),
      add column if not exists created_by text not null default ''assistant'',
      add column if not exists updated_by text not null default ''assistant'',
      add column if not exists deleted_at timestamptz,
      add column if not exists rev bigint not null default 0', t);
    execute format('create index if not exists %I on fathom.%I (user_id, rev)', t || '_user_rev', t);
  end loop;
end $$;
create index if not exists blocks_user_start on fathom.blocks (user_id, start_at);
create index if not exists blocks_subject on fathom.blocks (subject_id);
create index if not exists blocks_chapter on fathom.blocks (chapter_id);
create index if not exists blocks_test on fathom.blocks (test_id);
create index if not exists chapters_subject on fathom.chapters (subject_id);
create index if not exists tests_subject on fathom.tests (subject_id);
create index if not exists sessions_user_start on fathom.sessions (user_id, started_at);
create index if not exists sessions_block on fathom.sessions (block_id);
create index if not exists sessions_subject on fathom.sessions (subject_id);
create index if not exists sessions_chapter on fathom.sessions (chapter_id);
create index if not exists calendar_user_start on fathom.calendar_events (user_id, start_at);
create index if not exists block_moves_block on fathom.block_moves (block_id);
create index if not exists block_moves_user on fathom.block_moves (user_id);

-- Stamps each change so the app can ask for "everything since".
create or replace function fathom.stamp() returns trigger
language plpgsql security definer set search_path = '' as $$
declare who text := case when auth.uid() is null then 'assistant' else 'app' end;
begin
  new.rev := nextval('fathom.rev_seq');
  new.updated_at := now();
  new.updated_by := who;
  if tg_op = 'INSERT' then
    new.created_by := who;
  else
    new.user_id := old.user_id;
    new.created_by := old.created_by;
    new.created_at := old.created_at;
  end if;
  return new;
end $$;

-- "delete" only hides the row, so the phone hears about it. Deleting the whole account still deletes everything.
create or replace function fathom.soft_delete() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if not exists (select 1 from auth.users where id = old.user_id) then return old; end if;
  if pg_trigger_depth() > 1 then return old; end if;
  execute format('update fathom.%I set deleted_at = coalesce(deleted_at, now()) where id = $1', tg_table_name) using old.id;
  return null;
end $$;

do $$
declare t text;
begin
  foreach t in array array['settings','subjects','chapters','tests','blocks','sessions','calendar_events'] loop
    execute format('drop trigger if exists stamp on fathom.%I', t);
    execute format('create trigger stamp before insert or update on fathom.%I for each row execute function fathom.stamp()', t);
    execute format('drop trigger if exists soft_delete on fathom.%I', t);
    execute format('create trigger soft_delete before delete on fathom.%I for each row execute function fathom.soft_delete()', t);
  end loop;
end $$;

-- ── Blocks: meals stay free, ticking off keeps its time, moves are remembered ────────────────────────────────

create or replace function fathom.meal_clash(p_user uuid, p_start timestamptz, p_end timestamptz) returns text
language sql stable security definer set search_path = '' as $$
  select m->>'name' || ' (' || (m->>'start') || '–' || (m->>'end') || ')'
  from fathom.settings s,
       jsonb_array_elements(s.meals) m,
       generate_series(date_trunc('day', p_start at time zone s.timezone), date_trunc('day', p_end at time zone s.timezone), interval '1 day') d
  where s.user_id = p_user
    and (d + (m->>'start')::time) at time zone s.timezone < p_end
    and (d + (m->>'end')::time) at time zone s.timezone > p_start
  limit 1;
$$;

create or replace function fathom.check_block() returns trigger
language plpgsql security definer set search_path = '' as $$
declare clash text;
begin
  -- The app keeps meals free itself (it knows where the phone is). This stops SQL from planning over one.
  if auth.uid() is null and new.deleted_at is null and new.status = 'planned'
     and (tg_op = 'INSERT' or (new.start_at, new.end_at) is distinct from (old.start_at, old.end_at)) then
    clash := fathom.meal_clash(new.user_id, new.start_at, new.end_at);
    if clash is not null then
      raise exception 'That overlaps %, which stays free.', clash using hint = 'select * from fathom.free_slots(date, date) lists the open times.';
    end if;
  end if;
  if new.status = 'done' and new.done_at is null then new.done_at := now(); end if;
  if new.status <> 'done' then new.done_at := null; end if;
  return new;
end $$;
drop trigger if exists check_block on fathom.blocks;
create trigger check_block before insert or update on fathom.blocks for each row execute function fathom.check_block();

create or replace function fathom.log_move() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into fathom.block_moves (user_id, block_id, moved_by, from_start, to_start, counted)
  values (new.user_id, new.id, new.updated_by, old.start_at, new.start_at, new.push_count > old.push_count);
  return null;
end $$;
drop trigger if exists log_move on fathom.blocks;
create trigger log_move after update of start_at on fathom.blocks for each row
  when (old.start_at is distinct from new.start_at) execute function fathom.log_move();

-- ── Row-level security ───────────────────────────────────────────────────────────────────────────────────────

do $$
declare t text;
begin
  foreach t in array array['settings','subjects','chapters','tests','blocks','sessions','calendar_events'] loop
    execute format('alter table fathom.%I enable row level security', t);
    execute format('drop policy if exists "own rows" on fathom.%I', t);
    execute format('create policy "own rows" on fathom.%I for all to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()))', t);
    execute format('revoke all on fathom.%I from public, anon', t);
    execute format('grant select, insert, update on fathom.%I to authenticated', t);
    execute format('grant all on fathom.%I to service_role', t);
  end loop;
end $$;
alter table fathom.block_moves enable row level security;
drop policy if exists "own moves" on fathom.block_moves;
create policy "own moves" on fathom.block_moves for select to authenticated using (user_id = (select auth.uid()));
revoke all on fathom.block_moves from public, anon;
grant select on fathom.block_moves to authenticated;
grant all on fathom.block_moves to service_role;
grant usage on all sequences in schema fathom to service_role;

-- ── For the assistant ────────────────────────────────────────────────────────────────────────────────────────

-- The person put it off: this counts, and their stray grows.
create or replace function fathom.push_block(block uuid, new_start timestamptz) returns fathom.blocks
language plpgsql set search_path = '' as $$
declare b fathom.blocks;
begin
  update fathom.blocks set start_at = new_start, end_at = new_start + (end_at - start_at),
    push_count = push_count + (new_start > start_at)::int,
    pushed_at = case when new_start > start_at then now() else pushed_at end
  where id = block and deleted_at is null returning * into b;
  if b.id is null then raise exception 'No block %', block; end if;
  return b;
end $$;

-- A plan changed around them (a clash, a better slot): this never counts against them.
create or replace function fathom.move_block(block uuid, new_start timestamptz) returns fathom.blocks
language plpgsql set search_path = '' as $$
declare b fathom.blocks;
begin
  update fathom.blocks set start_at = new_start, end_at = new_start + (end_at - start_at)
  where id = block and deleted_at is null returning * into b;
  if b.id is null then raise exception 'No block %', block; end if;
  return b;
end $$;

-- Open times between two days (their local dates), clear of meals, calendar events and planned blocks.
create or replace function fathom.free_slots(from_day date, to_day date, minutes int default null)
returns table (day date, starts timestamptz, ends timestamptz, local_time text, fits int)
language sql stable set search_path = '' as $$
  with s as (select * from fathom.settings where user_id = fathom.owner()),
  want as (select make_interval(mins => coalesce(minutes, s.focus_minutes)) as len, s.* from s),
  days as (select d::date as day, w.* from want w, generate_series(from_day, to_day, interval '1 day') d),
  open as (
    select day, len, timezone, tstzrange(
      greatest((day + day_start::time) at time zone timezone, date_bin('15 minutes', now() + interval '15 minutes', timestamptz '2000-01-01')),
      case when day_end = '24:00' then ((day + 1)::timestamp) at time zone timezone else (day + day_end::time) at time zone timezone end) as r
    from days
    where case when day_end = '24:00' then ((day + 1)::timestamp) at time zone timezone else (day + day_end::time) at time zone timezone end
          > greatest((day + day_start::time) at time zone timezone, date_bin('15 minutes', now() + interval '15 minutes', timestamptz '2000-01-01'))
  ),
  busy as (
    select tstzrange((d.day + (m->>'start')::time) at time zone d.timezone, (d.day + (m->>'end')::time) at time zone d.timezone) as r
    from days d, jsonb_array_elements(d.meals) m
    union all
    select tstzrange(start_at, end_at) from fathom.calendar_events
    where user_id = fathom.owner() and deleted_at is null and not all_day and end_at > start_at
    union all
    select tstzrange(start_at, end_at) from fathom.blocks
    where user_id = fathom.owner() and deleted_at is null and status = 'planned'
  ),
  gaps as (
    select o.day, o.len, o.timezone, unnest(tstzmultirange(o.r) - coalesce((select range_agg(b.r) from busy b where b.r && o.r), '{}'::tstzmultirange)) as g
    from open o
  )
  select day, lower(g), upper(g),
         to_char(lower(g) at time zone timezone, 'HH24:MI') || '–' || to_char(upper(g) at time zone timezone, 'HH24:MI'),
         floor(extract(epoch from upper(g) - lower(g)) / extract(epoch from len))::int
  from gaps where upper(g) - lower(g) >= len order by lower(g);
$$;

-- The plan as people talk about it: names, local times, and what state each block is in.
create or replace view fathom.agenda with (security_invoker = true) as
select b.id, s.name as subject, coalesce(nullif(b.title, ''), c.title, s.name) as title, c.number as chapter_number, c.title as chapter,
       t.title as test, to_char(b.start_at at time zone st.timezone, 'Dy DD Mon HH24:MI') as starts, b.start_at, b.end_at,
       case when b.status <> 'planned' then b.status
            when b.end_at > now() then 'planned'
            when b.end_at > now() - interval '3 days' then 'slipped'
            else 'swam_off' end as state,
       b.push_count as times_put_off, b.note, b.user_id
from fathom.blocks b
join fathom.settings st on st.user_id = b.user_id
left join fathom.subjects s on s.id = b.subject_id
left join fathom.chapters c on c.id = b.chapter_id
left join fathom.tests t on t.id = b.test_id
where b.deleted_at is null;

-- How each session went.
create or replace view fathom.session_log with (security_invoker = true) as
select x.id, to_char(x.started_at at time zone st.timezone, 'Dy DD Mon HH24:MI') as started, s.name as subject, x.title,
       round(x.focused_seconds / 60.0)::int as focused_minutes, x.planned_minutes, x.drift_count as times_wandered,
       round(x.drift_seconds / 60.0)::int as minutes_away, x.outcome, x.stray_pushes as had_been_put_off,
       round(x.focused_seconds / 60.0 * 4)::int + x.bonus_m as metres, x.started_at, x.block_id, x.user_id
from fathom.sessions x
join fathom.settings st on st.user_id = x.user_id
left join fathom.subjects s on s.id = x.subject_id
where x.deleted_at is null;

-- One line on how it's going.
create or replace view fathom.progress with (security_invoker = true) as
select st.user_id,
       coalesce((select sum(metres) from fathom.session_log l where l.user_id = st.user_id), 0) as metres_reached,
       coalesce((select sum(focused_minutes) from fathom.session_log l where l.user_id = st.user_id
                 and (l.started_at at time zone st.timezone)::date = (now() at time zone st.timezone)::date), 0) as minutes_today,
       coalesce((select sum(focused_minutes) from fathom.session_log l where l.user_id = st.user_id and l.started_at > now() - interval '7 days'), 0) as minutes_7_days,
       (select max(started_at) from fathom.session_log l where l.user_id = st.user_id) as last_session,
       (select count(*) from fathom.agenda a where a.user_id = st.user_id and a.state = 'slipped') as slipped_blocks,
       (select count(*) from fathom.agenda a where a.user_id = st.user_id and a.state = 'planned') as planned_blocks
from fathom.settings st where st.deleted_at is null;

revoke all on fathom.agenda, fathom.session_log, fathom.progress from public, anon;
grant select on fathom.agenda, fathom.session_log, fathom.progress to authenticated, service_role;

-- ── The app's one door ───────────────────────────────────────────────────────────────────────────────────────

-- Applies the phone's changes ([{table, id, fields}]) and returns every row changed since `p_since`. Runs as the
-- signed-in person, so row-level security decides what it can see and touch. A change that can't be applied is
-- reported back and skipped, so one bad row never blocks the rest.
create or replace function public.fathom_sync(p_since bigint default 0, p_changes jsonb default '[]') returns jsonb
language plpgsql security invoker set search_path = '' as $$
declare
  tables constant text[] := array['settings','subjects','chapters','tests','blocks','sessions','calendar_events'];
  private constant text[] := array['id','user_id','rev','created_at','updated_at','created_by','updated_by','external_id'];
  c jsonb; t text; cols text; row_id uuid; hit int;
  rejected jsonb := '[]'; rows jsonb := '{}'; part jsonb; top bigint := p_since;
begin
  if auth.uid() is null then raise exception 'Sign in first' using errcode = '42501'; end if;
  insert into fathom.settings (user_id) values (auth.uid()) on conflict (user_id) do nothing;

  for c in select * from jsonb_array_elements(p_changes) loop
    begin
      t := c->>'table';
      row_id := (c->>'id')::uuid;
      if t is null or not t = any (tables) then raise exception 'Unknown table %', t; end if;
      select string_agg(quote_ident(a.attname), ', ' order by a.attnum) into cols
      from pg_catalog.pg_attribute a
      where a.attrelid = ('fathom.' || quote_ident(t))::regclass and a.attnum > 0 and not a.attisdropped
        and c->'fields' ? a.attname and not a.attname = any (private);
      if t = 'settings' then row_id := (select id from fathom.settings where user_id = auth.uid()); end if;
      if cols is not null then
        execute format('update fathom.%1$I x set (%2$s) = (select %2$s from jsonb_populate_record(null::fathom.%1$I, $1)) where x.id = $2', t, cols)
          using c->'fields', row_id;
        get diagnostics hit = row_count;
        if hit = 0 then
          execute format('insert into fathom.%1$I (id, user_id, %2$s) select $2, auth.uid(), %2$s from jsonb_populate_record(null::fathom.%1$I, $1)', t, cols)
            using c->'fields', row_id;
        end if;
      end if;
    exception when others then
      rejected := rejected || jsonb_build_object('table', t, 'id', c->>'id', 'error', sqlerrm);
    end;
  end loop;

  foreach t in array tables loop
    execute format('select coalesce(jsonb_agg(to_jsonb(x) - ''user_id'' - ''external_id'' order by x.rev), ''[]''), greatest($2, max(x.rev)) from fathom.%I x where x.user_id = auth.uid() and x.rev > $1', t)
      into part, top using p_since, top;
    rows := rows || jsonb_build_object(t, part);
  end loop;
  return jsonb_build_object('rev', top, 'rows', rows, 'rejected', rejected);
end $$;

revoke all on function public.fathom_sync(bigint, jsonb) from public, anon;
grant execute on function public.fathom_sync(bigint, jsonb) to authenticated;
revoke all on all functions in schema fathom from public, anon;
grant execute on function fathom.owner() to authenticated, service_role;
grant execute on function fathom.push_block(uuid, timestamptz), fathom.move_block(uuid, timestamptz), fathom.free_slots(date, date, int) to service_role;

-- The app listens for these while it's open, so changes show up straight away.
do $$
declare t text;
begin
  if not exists (select 1 from pg_publication where pubname = 'supabase_realtime') then return; end if;
  foreach t in array array['settings','subjects','chapters','tests','blocks','sessions','calendar_events'] loop
    if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'fathom' and tablename = t) then
      execute format('alter publication supabase_realtime add table fathom.%I', t);
    end if;
  end loop;
end $$;
