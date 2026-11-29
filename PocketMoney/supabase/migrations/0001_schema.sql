-- Pocket Money: tables, row-level security and the single-user guard.
-- Money is whole paise in bigint. Every table has user_id and a policy of user_id = auth.uid().

create extension if not exists pgcrypto with schema extensions;

create table public.categories (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name text not null,
  details text not null default '',
  symbol text not null default 'circle.fill',
  color_hex text not null default '#8C8C87',
  sort_order int not null default 0,
  archived boolean not null default false,
  updated_at timestamptz not null default now()
);

create table public.cycle_settings (
  user_id uuid primary key default auth.uid() references auth.users(id) on delete cascade,
  reset_day int not null check (reset_day between 1 and 31),
  reset_amount_paise bigint not null check (reset_amount_paise >= 0),
  start_balance_paise bigint,
  started_at timestamptz,
  tz text not null default 'Asia/Kolkata',
  weekly_check_dow int not null default 0,
  updated_at timestamptz not null default now()
);

create table public.paybacks (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name text not null,
  reason text not null default '',
  amount_paise bigint not null check (amount_paise > 0),
  due_date date not null,
  created_at timestamptz not null default now(),
  paid_at timestamptz,
  updated_at timestamptz not null default now()
);

create table public.upcoming (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name text not null,
  amount_paise bigint not null check (amount_paise > 0),
  next_date date not null,
  repeat text not null default 'monthly' check (repeat in ('once','weekly','monthly','yearly','every28')),
  category_id uuid references public.categories(id) on delete set null,
  is_subscription boolean not null default true,
  payee_hint text,
  updated_at timestamptz not null default now()
);

create table public.payments (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  amount_paise bigint not null check (amount_paise > 0),
  direction text not null default 'debit' check (direction in ('debit','credit')),
  payee_name text,
  payee_upi text,
  paid_at timestamptz not null default now(),
  status text not null default 'completed' check (status in ('completed','pending','failed')),
  upi_txn_id text,
  note text,
  category_id uuid references public.categories(id) on delete set null,
  category_source text check (category_source in ('rule','ai','you')),
  -- needs_category: couldn't sort or couldn't read fully; to_confirm: sorted, waiting for a look;
  -- auto_logged: saved straight away (Back Tap), shown in the Inbox only to glance at; done: cleared.
  inbox_state text not null default 'to_confirm' check (inbox_state in ('needs_category','to_confirm','auto_logged','done')),
  source text not null default 'app' check (source in ('share','back_tap','app','statement','manual')),
  confidence real not null default 0,
  raw_text text,
  payback_id uuid references public.paybacks(id) on delete set null,
  updated_at timestamptz not null default now()
);
create unique index payments_user_txn on public.payments(user_id, upi_txn_id) where upi_txn_id is not null;
create index payments_user_time on public.payments(user_id, paid_at desc);

create table public.payee_rules (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  match_kind text not null check (match_kind in ('upi_id','name_contains')),
  value text not null,
  category_id uuid not null references public.categories(id) on delete cascade,
  updated_at timestamptz not null default now()
);

create table public.summary_cache (
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  cycle_start date not null,
  generated_at timestamptz not null default now(),
  text text not null,
  primary key (user_id, cycle_start)
);

create table public.statement_imports (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  period text not null,
  imported_at timestamptz not null default now(),
  added int not null default 0,
  matched int not null default 0
);

create table public.receipt_log (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  received_at timestamptz not null default now(),
  raw_text text not null,
  source text not null,
  result jsonb,
  payment_id uuid references public.payments(id) on delete set null
);

create table public.device_tokens (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  label text not null,
  scope text not null check (scope in ('log','read')),
  token_hash text not null unique,
  created_at timestamptz not null default now(),
  last_used_at timestamptz,
  revoked_at timestamptz
);

-- row-level security on every table
do $$
declare t text;
begin
  foreach t in array array['categories','cycle_settings','paybacks','upcoming','payments','payee_rules','summary_cache','statement_imports','receipt_log','device_tokens'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('create policy own_rows on public.%I for all to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()))', t);
  end loop;
end $$;

-- device tokens: the app may list and revoke them, but only the create function writes the hash
revoke insert, update on public.device_tokens from authenticated;
grant update (revoked_at, label) on public.device_tokens to authenticated;
revoke all on public.receipt_log from anon;

-- keep updated_at current for sync
create or replace function public.touch_updated_at() returns trigger language plpgsql set search_path = '' as $$
begin new.updated_at := now(); return new; end $$;
do $$
declare t text;
begin
  foreach t in array array['categories','cycle_settings','paybacks','upcoming','payments','payee_rules'] loop
    execute format('create trigger touch before update on public.%I for each row execute function public.touch_updated_at()', t);
  end loop;
end $$;

-- only one person can ever have an account: the first sign-in creates it, any later sign-up is refused
create or replace function public.only_one_user() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if exists (select 1 from auth.users) then
    raise exception 'Sign-ups are closed for this app';
  end if;
  return new;
end $$;
create trigger only_one_user before insert on auth.users for each row execute function public.only_one_user();

-- starter categories for a new account
create or replace function public.seed_categories() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.categories (user_id, name, details, symbol, color_hex, sort_order) values
    (new.id, 'Food and snacks', 'canteen, chai, Swiggy, Zomato, bakery, anything I eat', 'fork.knife', '#D6B38E', 0),
    (new.id, 'Transport', 'auto, Rapido, Uber, metro, bus', 'tram.fill', '#8FB2C8', 1),
    (new.id, 'Books and stationery', 'notebooks, pens, printouts, book shops', 'book.closed.fill', '#A6BE93', 2),
    (new.id, 'Entertainment', 'movies, games, BookMyShow, concerts', 'popcorn.fill', '#C39BB7', 3),
    (new.id, 'Shopping', 'clothes, gadgets, online orders, general stores', 'bag.fill', '#CF8E7C', 4),
    (new.id, 'Recharge and bills', 'phone recharge, Spotify, iCloud, subscriptions', 'bolt.fill', '#9DA0D4', 5),
    (new.id, 'Gifts', 'presents for friends and family', 'gift.fill', '#D9A3A3', 6),
    (new.id, 'Other', 'anything that fits nowhere else', 'circle.fill', '#8C8C87', 7);
  return new;
end $$;
create trigger seed_categories after insert on auth.users for each row execute function public.seed_categories();
