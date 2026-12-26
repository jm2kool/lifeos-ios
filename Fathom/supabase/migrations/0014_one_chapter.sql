-- One chapter to a block, so each is its own line in the to-do list and finishing early leaves a break. What wasn't done is pulled out
-- to be planned again. Safe to run again.

-- ── One chapter to a block ───────────────────────────────────────────────────────────────────────────────────

-- Refuses a planned block with several chapters from SQL. Taking chapters out of an old one is fine, and so is what the app sends.
create or replace function fathom.one_chapter() returns trigger
language plpgsql set search_path = '' as $$
begin
  if auth.uid() is null and new.deleted_at is null and new.status = 'planned' and cardinality(new.chapter_ids) > 1 then
    if tg_op = 'INSERT' or not new.chapter_ids <@ old.chapter_ids then
      raise exception 'One chapter to a block, please. They asked for that.'
        using hint = 'Make a block for each chapter. For one that is there already: select * from fathom.split_block(''<block id>'', ''Force, Refraction'');';
    end if;
  end if;
  return new;
end $$;
revoke all on function fathom.one_chapter() from public, anon;
-- After match_chapters, which fills chapter_ids in: triggers run by name.
drop trigger if exists one_chapter on fathom.blocks;
create trigger one_chapter before insert or update on fathom.blocks for each row execute function fathom.one_chapter();

-- ── For the assistant ────────────────────────────────────────────────────────────────────────────────────────

-- The names set_chapters understands, from 0010, on their own so split_block can use them too.
create or replace function fathom.find_chapters(subject uuid, chapters text) returns uuid[]
language plpgsql stable set search_path = '' as $$
declare words text[]; i int := 1; upto int; piece text; hits uuid[]; ids uuid[] := '{}';
begin
  if subject is null then raise exception 'That block has no subject yet. Set its subject_id first.'; end if;
  words := array(select btrim(w) from unnest(string_to_array(coalesce(chapters, ''), ',')) with ordinality u(w, n) where btrim(w) <> '' order by n);
  while i <= cardinality(words) loop
    hits := '{}';
    -- The whole name or its number first, then part of one. The longest run of words that fits wins.
    <<looking>>
    for way in 1..2 loop
      for j in reverse cardinality(words)..i loop
        piece := lower(array_to_string(words[i:j], ', '));
        hits := array(select c.id from fathom.chapters c where c.subject_id = find_chapters.subject and c.deleted_at is null
          and case way when 1 then lower(c.title) = piece or c.number::text = regexp_replace(piece, '^(chapter|ch\.?)\s*', '')
                       else piece !~ '^\d+$' and position(piece in lower(c.title)) > 0 end);
        if cardinality(hits) = 1 then upto := j; exit looking; end if;
      end loop;
    end loop;
    if cardinality(hits) <> 1 then
      raise exception '% chapter called "%" in that subject.', case when cardinality(hits) = 0 then 'No' else 'More than one' end, words[i]
        using hint = 'It has: ' || coalesce((select string_agg(c.number || ' ' || c.title, '; ' order by c.sort, c.number) from fathom.chapters c where c.subject_id = find_chapters.subject and c.deleted_at is null), 'none');
    end if;
    if not hits[1] = any (ids) then ids := ids || hits[1]; end if;
    i := upto + 1;
  end loop;
  return ids;
end $$;

-- Says which chapter a block is for, by name or number. Answers with the full name.
create or replace function fathom.set_chapters(block uuid, chapters text) returns text
language plpgsql set search_path = '' as $$
declare b fathom.blocks; ids uuid[];
begin
  select * into b from fathom.blocks x where x.id = set_chapters.block and x.deleted_at is null;
  if not found then raise exception 'No block %', block; end if;
  ids := fathom.find_chapters(b.subject_id, chapters);
  update fathom.blocks x set chapter_ids = ids where x.id = b.id;
  return coalesce((select string_agg(c.title, ', ' order by u.n) from unnest(ids) with ordinality u(id, n) join fathom.chapters c on c.id = u.id), 'No chapters');
end $$;

-- Turns a block with several chapters into one block for each, sharing out its time. Name them if the block doesn't say yet. The first
-- keeps the block's id, its external_id and how often it was put off. Answers with all of them.
create or replace function fathom.split_block(block uuid, chapters text default null)
returns table (id uuid, chapter text, starts timestamptz, ends timestamptz)
language plpgsql set search_path = '' as $$
declare b fathom.blocks; ids uuid[]; made uuid[]; one uuid; n int; each interval; at timestamptz;
begin
  select * into b from fathom.blocks x where x.id = split_block.block and x.deleted_at is null and x.status = 'planned';
  if not found then raise exception 'No planned block %', block; end if;
  ids := case when chapters is null
    then array(select c.id from unnest(b.chapter_ids) with ordinality u(id, k) join fathom.chapters c on c.id = u.id and c.deleted_at is null order by u.k)
    else fathom.find_chapters(b.subject_id, chapters) end;
  n := cardinality(ids);
  if n = 0 then raise exception 'Nobody has said which chapters that block is for. Name them: fathom.split_block(block, ''Force, Refraction'').'; end if;
  each := make_interval(mins => floor(extract(epoch from b.end_at - b.start_at) / 60 / n)::int);
  if n > 1 and each < interval '5 minutes' then raise exception 'That leaves under five minutes each. Give some of them a time of their own first.'; end if;
  update fathom.blocks x set chapter_ids = ids[1:1], title = case when n > 1 then '' else x.title end,
    end_at = case when n > 1 then b.start_at + each else x.end_at end where x.id = b.id;
  made := array[b.id];
  for i in 2..n loop
    at := b.start_at + each * (i - 1);
    insert into fathom.blocks (user_id, subject_id, chapter_ids, test_id, note, start_at, end_at)
    values (b.user_id, b.subject_id, ids[i:i], b.test_id, b.note, at, case when i = n then b.end_at else at + each end) returning blocks.id into one;
    made := made || one;
  end loop;
  return query select x.id, c.title, x.start_at, x.end_at from fathom.blocks x join fathom.chapters c on c.id = x.chapter_id where x.id = any (made) order by x.start_at;
end $$;

-- Chapters from the days before today that weren't done, haven't been done since, and have no new time yet, the latest first.
-- The same ones as Todo.leftovers in Core/Todo.swift.
create or replace view fathom.leftovers with (security_invoker = true) as
select l.block_id, l.chapter_id, l.subject, l.chapter, to_char(l.start_at at time zone l.timezone, 'Dy DD Mon HH24:MI') as was, l.minutes, l.times_put_off, l.start_at, l.user_id
from (
  select b.id as block_id, c.id as chapter_id, s.name as subject, coalesce(c.title, nullif(b.title, ''), s.name) as chapter, b.start_at, st.timezone, b.user_id,
         floor(extract(epoch from b.end_at - b.start_at) / 60 / greatest(1, k.live))::int as minutes, b.push_count as times_put_off,
         row_number() over (partition by b.user_id, coalesce(c.id, b.id) order by b.start_at desc, b.id) as nth, t.today
  from fathom.blocks b
  join fathom.settings st on st.user_id = b.user_id
  cross join lateral (select date_trunc('day', now() at time zone st.timezone) at time zone st.timezone as today) t
  cross join lateral (select count(*) as live from fathom.chapters x where x.id = any (b.chapter_ids) and x.deleted_at is null) k
  left join fathom.subjects s on s.id = b.subject_id
  left join fathom.chapters c on c.id = any (b.chapter_ids) and c.deleted_at is null
  where b.deleted_at is null and b.status = 'planned' and b.start_at < t.today and b.start_at >= t.today - interval '14 days' and b.end_at <= now()
    and (c.id is null or not exists (select 1 from fathom.blocks o where o.user_id = b.user_id and o.id <> b.id and o.deleted_at is null and c.id = any (o.chapter_ids)
      and (o.status = 'planned' and o.start_at >= t.today or o.status = 'done' and greatest(o.start_at, o.done_at) >= b.start_at)))
) l where l.nth = 1
order by l.start_at desc;

-- Gives one chapter that wasn't done a new time, in a block of its own. It counts as put off, so its stray stays with it. The length
-- is its share of the old block unless you say. Leave the chapter null for a block that has none.
create or replace function fathom.replan(block uuid, chapter uuid, starts timestamptz, minutes int default null) returns text
language plpgsql set search_path = '' as $$
declare b fathom.blocks; st fathom.settings; n int; ends timestamptz; hit text; what text; alone boolean;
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
  if alone then
    update fathom.blocks x set start_at = starts, end_at = ends, push_count = x.push_count + 1, pushed_at = now() where x.id = b.id;
  else
    update fathom.blocks x set chapter_ids = array_remove(x.chapter_ids, chapter), title = '' where x.id = b.id;
    insert into fathom.blocks (user_id, subject_id, chapter_ids, test_id, start_at, end_at, push_count, pushed_at)
    values (b.user_id, b.subject_id, array[chapter], b.test_id, starts, ends, b.push_count + 1, now());
  end if;
  what := coalesce((select c.title from fathom.chapters c where c.id = chapter), nullif(b.title, ''), 'It');
  return what || ' is planned for ' || to_char(starts at time zone st.timezone, 'Dy DD Mon HH24:MI') || '–' || to_char(ends at time zone st.timezone, 'HH24:MI') || '.';
end $$;

revoke all on fathom.leftovers from public, anon, authenticated;
grant select on fathom.leftovers to service_role;
revoke all on function fathom.find_chapters(uuid, text), fathom.set_chapters(uuid, text), fathom.split_block(uuid, text), fathom.replan(uuid, uuid, timestamptz, int) from public, anon, authenticated;
grant execute on function fathom.find_chapters(uuid, text), fathom.set_chapters(uuid, text), fathom.split_block(uuid, text), fathom.replan(uuid, uuid, timestamptz, int) to service_role;
