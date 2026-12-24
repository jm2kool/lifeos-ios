-- The Scriptable widget: a read-only key of its own, and one function that answers it with everything it draws.
-- Also two small columns the app fills in: the dive going on now, and the animal each session brought.

alter table fathom.settings add column if not exists dive jsonb;
alter table fathom.sessions add column if not exists met text;

create table if not exists fathom.widget_keys (
  user_id uuid primary key references auth.users on delete cascade,
  key_hash text not null unique,
  created_at timestamptz not null default now(),
  last_used_at timestamptz
);
alter table fathom.widget_keys enable row level security;
drop policy if exists "own key" on fathom.widget_keys;
create policy "own key" on fathom.widget_keys for all to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
revoke all on fathom.widget_keys from public, anon;
grant select, insert, update, delete on fathom.widget_keys to authenticated;
grant all on fathom.widget_keys to service_role;

-- Makes a new key and returns it once. Only its hash is kept, and the old one stops working.
create or replace function public.fathom_new_widget_key() returns text
language plpgsql security invoker set search_path = '' as $$
declare k text := 'fathom_' || replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', '');
begin
  if auth.uid() is null then raise exception 'Sign in first' using errcode = '42501'; end if;
  insert into fathom.widget_keys (user_id, key_hash) values (auth.uid(), encode(sha256(convert_to(k, 'UTF8')), 'hex'))
  on conflict (user_id) do update set key_hash = excluded.key_hash, created_at = now(), last_used_at = null;
  return k;
end $$;
revoke all on function public.fathom_new_widget_key() from public, anon;
grant execute on function public.fathom_new_widget_key() to authenticated;

-- What the widget draws. Reads only, and only for whoever owns the key.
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
    'ok', true, 'as_of', now(), 'timezone', s.timezone, 'meals', s.meals, 'focus_minutes', s.focus_minutes, 'dive', s.dive,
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
