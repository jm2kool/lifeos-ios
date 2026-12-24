-- The shop: what was bought with sand dollars, and what's being worn. Sand dollars themselves aren't kept anywhere: there's one for
-- every ten metres, less what's in here. Safe to run again.

create table if not exists fathom.purchases (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default fathom.owner() references auth.users on delete cascade,
  key text not null,
  price int not null default 0 check (price >= 0),
  at timestamptz not null default now()
);
comment on table fathom.purchases is 'What they bought in the app''s shop, for sand dollars they earned by focusing. Written by the app only.';

alter table fathom.settings add column if not exists look jsonb;
alter table fathom.settings drop constraint if exists settings_look_check;
alter table fathom.settings add constraint settings_look_check check (look is null or jsonb_typeof(look) = 'object');
comment on column fathom.settings.look is 'What''s on, slot to key: {"hat": "beanie", "paint": "sunny"}. Null is nothing. Written by the app only.';

-- What every synced table has.
do $$
declare t text;
begin
  foreach t in array array['purchases'] loop
    execute format('alter table fathom.%I
      add column if not exists created_at timestamptz not null default now(),
      add column if not exists updated_at timestamptz not null default now(),
      add column if not exists created_by text not null default ''assistant'',
      add column if not exists updated_by text not null default ''assistant'',
      add column if not exists deleted_at timestamptz,
      add column if not exists rev bigint not null default 0', t);
    execute format('create index if not exists %I on fathom.%I (user_id, rev)', t || '_user_rev', t);
    execute format('drop trigger if exists stamp on fathom.%I', t);
    execute format('create trigger stamp before insert or update on fathom.%I for each row execute function fathom.stamp()', t);
    execute format('drop trigger if exists soft_delete on fathom.%I', t);
    execute format('create trigger soft_delete before delete on fathom.%I for each row execute function fathom.soft_delete()', t);
    execute format('alter table fathom.%I enable row level security', t);
    execute format('drop policy if exists "own rows" on fathom.%I', t);
    execute format('create policy "own rows" on fathom.%I for all to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()))', t);
    execute format('revoke all on fathom.%I from public, anon', t);
    execute format('grant select, insert, update on fathom.%I to authenticated', t);
    execute format('grant all on fathom.%I to service_role', t);
    if exists (select 1 from pg_publication where pubname = 'supabase_realtime')
       and not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'fathom' and tablename = t) then
      execute format('alter publication supabase_realtime add table fathom.%I', t);
    end if;
  end loop;
end $$;

-- Only what's still yours counts, and that column comes from the loop above.
create unique index if not exists purchases_once on fathom.purchases (user_id, key) where deleted_at is null;

-- The same function as in 0012, with purchases.
create or replace function public.fathom_sync(p_since bigint default 0, p_changes jsonb default '[]') returns jsonb
language plpgsql security invoker set search_path = '' as $$
declare
  tables constant text[] := array['settings','subjects','chapters','tests','blocks','sessions','calendar_events','requests','rewards','prizes','air','notes','finds','purchases'];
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
