-- Asking the assistant for something from the app, meals that can move (for a day or for good), and study sessions
-- copied from the calendar. Safe to run again.

-- ── Meals ────────────────────────────────────────────────────────────────────────────────────────────────────

-- A day that's different from the usual: {"2030-01-08": [{"name":"Lunch","start":"12:15","end":"13:00"}, …]}, all of that day's meals.
alter table fathom.settings add column if not exists meal_days jsonb not null default '{}' check (jsonb_typeof(meal_days) = 'object');
-- The Google event a block was copied from.
alter table fathom.blocks add column if not exists external_id text;
create unique index if not exists blocks_external on fathom.blocks (user_id, external_id);

create or replace function fathom.meals_on(p_user uuid, p_day date) returns table (name text, starts timestamptz, ends timestamptz, local_time text)
language sql stable security definer set search_path = '' as $$
  select m->>'name', (p_day + (m->>'start')::time) at time zone s.timezone, (p_day + (m->>'end')::time) at time zone s.timezone,
         (m->>'start') || '–' || (m->>'end')
  from fathom.settings s, jsonb_array_elements(coalesce(s.meal_days->to_char(p_day, 'YYYY-MM-DD'), s.meals)) m
  where s.user_id = p_user;
$$;

create or replace function fathom.meal_clash(p_user uuid, p_start timestamptz, p_end timestamptz) returns text
language sql stable security definer set search_path = '' as $$
  select m.name || ' (' || m.local_time || ')'
  from fathom.settings s,
       generate_series(date_trunc('day', p_start at time zone s.timezone), date_trunc('day', p_end at time zone s.timezone), interval '1 day') d,
       lateral fathom.meals_on(p_user, d::date) m
  where s.user_id = p_user and m.starts < p_end and m.ends > p_start
  limit 1;
$$;

create or replace function fathom.check_block() returns trigger
language plpgsql security definer set search_path = '' as $$
declare clash text;
begin
  -- The app keeps meals free itself (it knows where the phone is). This stops SQL from planning over one.
  -- One copied from the calendar is a fact, not a plan: it's let in, and the app asks what to do about it.
  if auth.uid() is null and new.deleted_at is null and new.status = 'planned' and new.external_id is null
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
    select tstzrange(m.starts, m.ends) as r from days d, lateral fathom.meals_on(d.user_id, d.day) m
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

-- ── Requests ─────────────────────────────────────────────────────────────────────────────────────────────────

create table if not exists fathom.requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default fathom.owner() references auth.users on delete cascade,
  message text not null,
  wish text not null default 'decide' check (wish in ('move_meal', 'move_study', 'decide')),
  day date,
  meal text,
  item_ids uuid[] not null default '{}',
  status text not null default 'open' check (status in ('open', 'done', 'declined')),
  reply text,
  answered_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  created_by text not null default 'assistant',
  updated_by text not null default 'assistant',
  deleted_at timestamptz,
  rev bigint not null default 0
);
create index if not exists requests_user_rev on fathom.requests (user_id, rev);
drop trigger if exists stamp on fathom.requests;
create trigger stamp before insert or update on fathom.requests for each row execute function fathom.stamp();
drop trigger if exists soft_delete on fathom.requests;
create trigger soft_delete before delete on fathom.requests for each row execute function fathom.soft_delete();
alter table fathom.requests enable row level security;
drop policy if exists "own rows" on fathom.requests;
create policy "own rows" on fathom.requests for all to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
revoke all on fathom.requests from public, anon;
grant select, insert, update on fathom.requests to authenticated;
grant all on fathom.requests to service_role;

-- ── For the assistant ────────────────────────────────────────────────────────────────────────────────────────

-- Everything in the next two weeks that runs into a meal. The meal itself, copied from the calendar, isn't a clash.
create or replace view fathom.clashes with (security_invoker = true) as
select d::date as day, m.name as meal, m.local_time as meal_time, x.kind, x.id, x.title,
       to_char(x.start_at at time zone st.timezone, 'HH24:MI') || '–' || to_char(x.end_at at time zone st.timezone, 'HH24:MI') as item_time,
       x.start_at, x.end_at, st.user_id
from fathom.settings st
cross join lateral generate_series((now() at time zone st.timezone)::date, (now() at time zone st.timezone)::date + 13, interval '1 day') d
cross join lateral fathom.meals_on(st.user_id, d::date) m
join lateral (
  select 'block' as kind, b.id, coalesce(nullif(b.title, ''), nullif(c.title, ''), s.name, 'Study') as title, b.start_at, b.end_at
  from fathom.blocks b left join fathom.chapters c on c.id = b.chapter_id left join fathom.subjects s on s.id = b.subject_id
  where b.user_id = st.user_id and b.deleted_at is null and b.status = 'planned'
  union all
  select 'event', e.id, e.title, e.start_at, e.end_at from fathom.calendar_events e
  where e.user_id = st.user_id and e.deleted_at is null and not e.all_day
) x on least(x.end_at, m.ends) - greatest(x.start_at, m.starts) >= interval '5 minutes'
where x.end_at > now() and strpos(lower(x.title), lower(m.name)) = 0 and x.title !~* '\m(meal|eat|food)\M'
order by x.start_at;

-- What the person asked for in the app and is waiting on.
create or replace view fathom.inbox with (security_invoker = true) as
select r.id, to_char(r.created_at at time zone st.timezone, 'Dy DD Mon HH24:MI') as asked, r.message, r.wish, r.day, r.meal, r.item_ids,
       (select count(*) from fathom.clashes c where c.user_id = r.user_id and c.day = r.day and c.meal = r.meal) as still_clashing, r.created_at, r.user_id
from fathom.requests r join fathom.settings st on st.user_id = r.user_id
where r.status = 'open' and r.deleted_at is null
order by r.created_at;

-- Says it's dealt with. The reply shows up in the app, so write it for a person.
create or replace function fathom.answer(request uuid, reply text, status text default 'done') returns text
language plpgsql set search_path = '' as $$
begin
  update fathom.requests r set reply = answer.reply, status = answer.status, answered_at = now() where r.id = request and r.deleted_at is null;
  if not found then raise exception 'No request %', request; end if;
  return 'Answered.';
end $$;

-- Changes a meal: for one day, or every day when no day is given. Null times skip it. Says what it still runs into.
create or replace function fathom.set_meal(meal text, starts text, ends text, on_day date default null) returns text
language plpgsql set search_path = '' as $$
declare
  u uuid := fathom.owner(); s fathom.settings; was jsonb; now_is jsonb; label text; hits text;
  clock constant text := '^([01][0-9]|2[0-3]):[0-5][0-9]$';
begin
  select * into s from fathom.settings where user_id = u;
  if s.id is null then raise exception 'No settings yet. Open Fathom and sign in first.'; end if;
  if (starts is null) <> (ends is null) or starts !~ clock or ends !~ clock or ends <= starts then
    raise exception 'Give both times like 13:00 and 14:00, with the end after the start, or null for both to skip the meal.';
  end if;
  was := case when on_day is null then s.meals else coalesce(s.meal_days->to_char(on_day, 'YYYY-MM-DD'), s.meals) end;
  select coalesce((select m->>'name' from jsonb_array_elements(was || s.meals) m where lower(m->>'name') = lower(trim(meal)) limit 1), initcap(trim(meal))) into label;
  select coalesce(jsonb_agg(m order by m->>'start'), '[]') into now_is from (
    select m from jsonb_array_elements(was) m where m->>'name' <> label
    union all select jsonb_build_object('name', label, 'start', starts, 'end', ends) where starts is not null
  ) x;
  if on_day is null then
    update fathom.settings set meals = now_is where user_id = u;
  else
    update fathom.settings set meal_days = jsonb_set(
      coalesce((select jsonb_object_agg(k, v) from jsonb_each(meal_days) e(k, v) where k >= to_char(current_date - 2, 'YYYY-MM-DD')), '{}'),
      array[to_char(on_day, 'YYYY-MM-DD')], now_is) where user_id = u;
  end if;
  select string_agg(to_char(c.day, 'DD Mon') || ' ' || c.title || ' (' || c.item_time || ')', ', ') into hits
  from fathom.clashes c where c.user_id = u and c.meal = label and (on_day is null or c.day = on_day);
  return label || coalesce(' is ' || starts || '–' || ends, ' is skipped') || coalesce(' on ' || to_char(on_day, 'DD Mon'), ' every day') || '.'
    || coalesce(' Still runs into: ' || hits || '.', '');
end $$;

revoke all on fathom.clashes, fathom.inbox from public, anon, authenticated;
grant select on fathom.clashes, fathom.inbox to service_role;
revoke all on function fathom.meals_on(uuid, date), fathom.meal_clash(uuid, timestamptz, timestamptz), fathom.check_block(), fathom.free_slots(date, date, int),
  fathom.answer(uuid, text, text), fathom.set_meal(text, text, text, date) from public, anon, authenticated;
grant execute on function fathom.meals_on(uuid, date), fathom.free_slots(date, date, int), fathom.answer(uuid, text, text), fathom.set_meal(text, text, text, date) to service_role;

-- ── The app and the widget ───────────────────────────────────────────────────────────────────────────────────

-- The same function as in 0001, with requests.
create or replace function public.fathom_sync(p_since bigint default 0, p_changes jsonb default '[]') returns jsonb
language plpgsql security invoker set search_path = '' as $$
declare
  tables constant text[] := array['settings','subjects','chapters','tests','blocks','sessions','calendar_events','requests'];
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

do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime')
     and not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'fathom' and tablename = 'requests') then
    alter publication supabase_realtime add table fathom.requests;
  end if;
end $$;

-- The same function as in 0004, with the meals of the day.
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
      where e.user_id = u and e.deleted_at is null and e.done_at is null and e.held_at > now() order by e.held_at limit 3) t), '[]')
  ) into out;
  return out;
end $$;
revoke all on function public.fathom_widget(text) from public;
grant execute on function public.fathom_widget(text) to anon, authenticated;
