-- To-do: one shared list that the iPhone app and Claude both read and write.
-- Lives in the Pocket Money Supabase project (same single account), in its own tables; nothing of Pocket Money's is touched.

create table if not exists public.todos (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  title text not null check (length(btrim(title)) between 1 and 300),
  notes text not null default '',
  due_date date,
  due_time time,
  done boolean not null default false,
  done_at timestamptz,
  added_by text not null default 'app' check (added_by in ('app', 'claude')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists todos_user_open on public.todos (user_id, done, due_date, due_time, created_at);

-- keeps updated_at and done_at right, whoever writes the row
create or replace function public.todos_touch() returns trigger language plpgsql set search_path = '' as $$
begin
  new.updated_at := now();
  if new.done and (tg_op = 'INSERT' or not old.done) then new.done_at := coalesce(new.done_at, now()); end if;
  if not new.done then new.done_at := null; end if;
  return new;
end $$;
drop trigger if exists todos_touch on public.todos;
create trigger todos_touch before insert or update on public.todos for each row execute function public.todos_touch();
revoke all on function public.todos_touch() from public, anon, authenticated;

alter table public.todos enable row level security;
drop policy if exists own_rows on public.todos;
create policy own_rows on public.todos for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
revoke all on public.todos from anon;

-- widget keys: the Scriptable widget reads the open list with a key made in the app; only the hash is kept
create table if not exists public.todo_tokens (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  token_hash text not null unique,
  created_at timestamptz not null default now(),
  last_used_at timestamptz,
  revoked_at timestamptz
);
alter table public.todo_tokens enable row level security;
drop policy if exists own_rows on public.todo_tokens;
create policy own_rows on public.todo_tokens for select to authenticated using (user_id = (select auth.uid()));
revoke all on public.todo_tokens from anon;
revoke insert, update, delete on public.todo_tokens from authenticated;

-- makes a new widget key (and retires the old ones); the plain key is shown once in the app
create or replace function public.new_todo_widget_key()
returns text language plpgsql security definer set search_path = '' as $$
declare tok text;
begin
  if auth.uid() is null then raise exception 'Sign in first'; end if;
  update public.todo_tokens set revoked_at = now() where user_id = auth.uid() and revoked_at is null;
  tok := 'td_read_' || encode(extensions.gen_random_bytes(24), 'hex');
  insert into public.todo_tokens (user_id, token_hash) values (auth.uid(), encode(extensions.digest(tok, 'sha256'), 'hex'));
  return tok;
end $$;
revoke all on function public.new_todo_widget_key() from public, anon;
grant execute on function public.new_todo_widget_key() to authenticated;

-- what the widget shows: open items, soonest first
create or replace function public.todo_widget(token text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare uid uuid; tid uuid; today date := (now() at time zone 'Asia/Kolkata')::date; items jsonb; n int;
begin
  select t.user_id, t.id into uid, tid from public.todo_tokens t
   where t.token_hash = encode(extensions.digest(token, 'sha256'), 'hex') and t.revoked_at is null;
  if uid is null then return jsonb_build_object('ok', false, 'message', 'Widget key not valid'); end if;
  update public.todo_tokens set last_used_at = now() where id = tid;
  select count(*) into n from public.todos where user_id = uid and not done;
  select coalesce(jsonb_agg(x), '[]'::jsonb) into items from (
    select title, due_date, to_char(due_time, 'HH24:MI') as due_time, (due_date < today) as overdue, (due_date = today) as today
      from public.todos where user_id = uid and not done
     order by due_date nulls last, due_time nulls last, created_at
     limit 12) x;
  return jsonb_build_object('ok', true, 'open', n, 'items', items, 'today', today, 'as_of', now());
end $$;
revoke all on function public.todo_widget(text) from public;
grant execute on function public.todo_widget(text) to anon, authenticated;
