-- Tab: what each Claude chat would have cost on the API. Lives in the Pocket Money Supabase project (same single account),
-- in its own tables; nothing of Pocket Money's or To-do's is touched.
-- Claude writes through tab_log() with the Supabase connector. The app only reads, apart from its settings row.

create table if not exists public.tab_projects (
  name text primary key check (length(btrim(name)) between 1 and 60),
  user_id uuid not null references auth.users(id) on delete cascade,
  slot int not null default 0 check (slot between 0 and 8),  -- fixed chart colour; 0 is grey, once all eight are taken
  created_at timestamptz not null default now()
);

create table if not exists public.tab_chats (
  id text primary key,                                       -- the Claude session id
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null,
  project text not null references public.tab_projects(name) on update cascade,
  kind text not null default 'app' check (kind in ('app', 'website', 'video', 'image', 'document', 'research', 'chat', 'other')),
  first_at timestamptz not null,
  last_at timestamptz not null,
  updated_at timestamptz not null default now()
);

-- usage by hour and model, so logging the same chat again corrects it instead of counting it twice
create table if not exists public.tab_usage (
  chat_id text not null references public.tab_chats(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  hour timestamptz not null,
  model text not null,
  input bigint not null default 0,
  output bigint not null default 0,
  cache_read bigint not null default 0,
  cache_write bigint not null default 0,
  cost_usd numeric(14,6) not null default 0,
  backfill boolean not null default false,                   -- a whole old chat on one line, dated when it ended
  primary key (chat_id, hour, model)
);

-- one line per finished piece of work: what was done, and what the chat had cost since the line before
create table if not exists public.tab_entries (
  id uuid primary key default gen_random_uuid(),
  chat_id text not null references public.tab_chats(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  label text not null check (length(btrim(label)) between 1 and 200),
  at timestamptz not null default now(),
  cost_usd numeric(14,6) not null default 0
);
create index if not exists tab_entries_chat on public.tab_entries (chat_id, at);

create table if not exists public.tab_settings (
  user_id uuid primary key default auth.uid() references auth.users(id) on delete cascade,
  plan_name text not null default '',
  plan_price numeric(12,2) not null default 0 check (plan_price >= 0),
  plan_currency text not null default 'INR' check (plan_currency in ('INR', 'USD')),
  updated_at timestamptz not null default now()
);

do $$ declare t text; begin
  foreach t in array array['tab_projects', 'tab_chats', 'tab_usage', 'tab_entries', 'tab_settings'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('drop policy if exists own_rows on public.%I', t);
    execute format('revoke all on public.%I from anon, authenticated', t);
    if t = 'tab_settings' then
      execute format('create policy own_rows on public.%I for all to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()))', t);
      execute format('grant select, insert, update on public.%I to authenticated', t);
    else
      execute format('create policy own_rows on public.%I for select to authenticated using (user_id = (select auth.uid()))', t);
      execute format('grant select on public.%I to authenticated', t);
    end if;
  end loop;
end $$;

-- Claude's way in. p: {id, title, project, kind, label, backfill, usage: [{h, m, i, o, r, w, c}]}
-- (hour, model, input, output, cache read, cache write, cost in dollars)
create or replace function public.tab_log(p jsonb)
returns jsonb language plpgsql set search_path = '' as $$
declare
  uid uuid; cid text := p->>'id'; proj text := btrim(p->>'project'); old boolean := coalesce((p->>'backfill')::boolean, false);
  first_h timestamptz; last_h timestamptz; back_h timestamptz; free int; total numeric; logged numeric; step numeric;
begin
  select id into strict uid from auth.users where email_confirmed_at is not null;
  select min((u->>'h')::timestamptz), max((u->>'h')::timestamptz) into first_h, last_h from jsonb_array_elements(p->'usage') u;
  if cid is null or first_h is null then raise exception 'Nothing to log: id and usage are needed'; end if;

  if not exists (select 1 from public.tab_projects where name = proj) then
    select coalesce(min(s), 0) into free from generate_series(1, 8) s where s not in (select slot from public.tab_projects);
    insert into public.tab_projects (name, user_id, slot) values (proj, uid, free);
  end if;

  insert into public.tab_chats as c (id, user_id, title, project, kind, first_at, last_at)
  values (cid, uid, p->>'title', proj, coalesce(p->>'kind', 'app'),
          coalesce((p->>'first_at')::timestamptz, first_h), coalesce((p->>'last_at')::timestamptz, last_h))
  on conflict (id) do update set title = excluded.title, project = excluded.project, kind = excluded.kind,
    first_at = least(c.first_at, excluded.first_at), last_at = greatest(c.last_at, excluded.last_at), updated_at = now();

  -- an old chat that is picked up again: its full record replaces the one-line summary, a partial one is added after it
  if not old then
    select max(hour) into back_h from public.tab_usage where chat_id = cid and backfill;
    if back_h is not null and first_h < back_h then
      delete from public.tab_usage where chat_id = cid and backfill;
      back_h := null;
    end if;
  end if;

  insert into public.tab_usage as t (chat_id, user_id, hour, model, input, output, cache_read, cache_write, cost_usd, backfill)
  select cid, uid, (u->>'h')::timestamptz, u->>'m', (u->>'i')::bigint, (u->>'o')::bigint, (u->>'r')::bigint, (u->>'w')::bigint, (u->>'c')::numeric, old
    from jsonb_array_elements(p->'usage') u
   where back_h is null or (u->>'h')::timestamptz > back_h
  on conflict (chat_id, hour, model) do update set input = excluded.input, output = excluded.output, cache_read = excluded.cache_read,
    cache_write = excluded.cache_write, cost_usd = excluded.cost_usd
    where excluded.cost_usd >= t.cost_usd;

  select coalesce(sum(cost_usd), 0) into total from public.tab_usage where chat_id = cid;
  select coalesce(sum(cost_usd), 0) into logged from public.tab_entries where chat_id = cid;
  step := greatest(total - logged, 0);
  if step > 0 and coalesce(btrim(p->>'label'), '') <> '' then
    insert into public.tab_entries (chat_id, user_id, label, at, cost_usd)
    values (cid, uid, btrim(p->>'label'), coalesce((p->>'last_at')::timestamptz, now()), step);
  end if;
  return jsonb_build_object('chat_usd', round(total, 2), 'this_work_usd', round(step, 2));
end $$;
revoke all on function public.tab_log(jsonb) from public, anon, authenticated;

-- everything the app shows, in one answer (row-level security still applies)
create or replace function public.tab_everything()
returns jsonb language sql stable set search_path = '' as $$
  select jsonb_build_object(
    'projects', coalesce((select jsonb_agg(jsonb_build_object('name', name, 'slot', slot)) from public.tab_projects), '[]'::jsonb),
    'chats', coalesce((select jsonb_agg(jsonb_build_object('id', id, 'title', title, 'project', project, 'kind', kind,
                                                           'first_at', first_at, 'last_at', last_at)) from public.tab_chats), '[]'::jsonb),
    'usage', coalesce((select jsonb_agg(jsonb_build_object('chat_id', chat_id, 'hour', hour, 'model', model, 'input', input, 'output', output,
                                                           'cache_read', cache_read, 'cache_write', cache_write, 'cost_usd', cost_usd)) from public.tab_usage), '[]'::jsonb),
    'entries', coalesce((select jsonb_agg(jsonb_build_object('id', id, 'chat_id', chat_id, 'label', label, 'at', at, 'cost_usd', cost_usd)) from public.tab_entries), '[]'::jsonb),
    'settings', (select jsonb_build_object('plan_name', plan_name, 'plan_price', plan_price, 'plan_currency', plan_currency) from public.tab_settings))
$$;
revoke all on function public.tab_everything() from public, anon;
grant execute on function public.tab_everything() to authenticated;
