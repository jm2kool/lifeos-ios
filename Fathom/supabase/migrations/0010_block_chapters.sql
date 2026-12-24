-- Exactly which chapters a block is for, as many as it covers, so nobody has to guess from its title. Safe to run again.
--
-- chapter_id stays, as the first of them, for anything that only knows about one. A chapter's done_at no longer means
-- finished: it's when they first said how hard it is, which is what starts it coming back round.

alter table fathom.blocks add column if not exists chapter_ids uuid[] not null default '{}';

-- Whichever of the two was written, the other follows.
create or replace function fathom.match_chapters() returns trigger
language plpgsql set search_path = '' as $$
begin
  new.chapter_ids := coalesce(new.chapter_ids, '{}');
  if (tg_op = 'INSERT' and new.chapter_ids <> '{}') or (tg_op = 'UPDATE' and new.chapter_ids is distinct from old.chapter_ids) then
    new.chapter_id := new.chapter_ids[1];
  elsif tg_op = 'INSERT' or new.chapter_id is distinct from old.chapter_id then
    new.chapter_ids := array_remove(array[new.chapter_id], null);
  end if;
  return new;
end $$;
revoke all on function fathom.match_chapters() from public, anon;

-- Blocks from before. Not stamped as changed, because nobody changed them.
alter table fathom.blocks disable trigger user;
update fathom.blocks set chapter_ids = array[chapter_id] where chapter_id is not null and chapter_ids = '{}';
alter table fathom.blocks enable trigger user;

drop trigger if exists match_chapters on fathom.blocks;
create trigger match_chapters before insert or update on fathom.blocks for each row execute function fathom.match_chapters();

-- ── For the assistant ────────────────────────────────────────────────────────────────────────────────────────

-- Says which chapters a block is for, by name or number, with commas: 'Force, Refraction' or '3, 4'. Names that have commas
-- of their own are fine, and part of a name will do if only one chapter in the subject has it. Answers with the full names.
create or replace function fathom.set_chapters(block uuid, chapters text) returns text
language plpgsql set search_path = '' as $$
declare b fathom.blocks; words text[]; i int := 1; upto int; piece text; hits uuid[]; ids uuid[] := '{}';
begin
  select * into b from fathom.blocks x where x.id = set_chapters.block and x.deleted_at is null;
  if not found then raise exception 'No block %', block; end if;
  if b.subject_id is null then raise exception 'That block has no subject yet. Set its subject_id first.'; end if;
  words := array(select btrim(w) from unnest(string_to_array(coalesce(chapters, ''), ',')) with ordinality u(w, n) where btrim(w) <> '' order by n);
  while i <= cardinality(words) loop
    hits := '{}';
    -- The whole name or its number first, then part of one. The longest run of words that fits wins.
    <<looking>>
    for way in 1..2 loop
      for j in reverse cardinality(words)..i loop
        piece := lower(array_to_string(words[i:j], ', '));
        hits := array(select c.id from fathom.chapters c where c.subject_id = b.subject_id and c.deleted_at is null
          and case way when 1 then lower(c.title) = piece or c.number::text = regexp_replace(piece, '^(chapter|ch\.?)\s*', '')
                       else piece !~ '^\d+$' and position(piece in lower(c.title)) > 0 end);
        if cardinality(hits) = 1 then upto := j; exit looking; end if;
      end loop;
    end loop;
    if cardinality(hits) <> 1 then
      raise exception '% chapter called "%" in that subject.', case when cardinality(hits) = 0 then 'No' else 'More than one' end, words[i]
        using hint = 'It has: ' || coalesce((select string_agg(c.number || ' ' || c.title, '; ' order by c.sort, c.number) from fathom.chapters c where c.subject_id = b.subject_id and c.deleted_at is null), 'none');
    end if;
    if not hits[1] = any (ids) then ids := ids || hits[1]; end if;
    i := upto + 1;
  end loop;
  update fathom.blocks x set chapter_ids = ids where x.id = b.id;
  return coalesce((select string_agg(c.title, ', ' order by u.n) from unnest(ids) with ordinality u(id, n) join fathom.chapters c on c.id = u.id), 'No chapters');
end $$;
revoke all on function fathom.set_chapters(uuid, text) from public, anon, authenticated;
grant execute on function fathom.set_chapters(uuid, text) to service_role;

-- The same view as in 0001, with every chapter in `chapter`, separated by commas. Null means nobody has said which.
create or replace view fathom.agenda with (security_invoker = true) as
select b.id, s.name as subject, coalesce(nullif(b.title, ''), n.names, s.name) as title, c.number as chapter_number, n.names as chapter,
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
left join lateral (select string_agg(x.title, ', ' order by u.n) as names
                   from unnest(b.chapter_ids) with ordinality u(id, n) join fathom.chapters x on x.id = u.id where x.deleted_at is null) n on true
where b.deleted_at is null;

-- The same as in 0006, but a chapter counts as planned when it's any of a block's chapters.
create or replace view fathom.revisions with (security_invoker = true) as
select c.id as chapter_id, s.name as subject, c.number, c.title as chapter, c.effort as how_hard,
       to_char(coalesce(c.revised_at, c.done_at) at time zone st.timezone, 'Dy DD Mon') as last_over, x.due,
       case when x.due <= (now() at time zone st.timezone)::date then 'due' else 'waiting' end as state,
       coalesce(c.revise_minutes, 25) as minutes,
       (select to_char(min(b.start_at) at time zone st.timezone, 'Dy DD Mon HH24:MI') from fathom.blocks b
        where c.id = any (b.chapter_ids) and b.deleted_at is null and b.status = 'planned' and b.end_at > now() - interval '3 days') as planned,
       c.user_id
from fathom.chapters c
join fathom.settings st on st.user_id = c.user_id
join fathom.subjects s on s.id = c.subject_id and s.deleted_at is null
cross join lateral (select (coalesce(c.revised_at, c.done_at) at time zone st.timezone)::date + coalesce(c.gap_days, 4) as due) x
where c.done_at is not null and c.deleted_at is null
order by state, minutes desc, x.due;

-- The same as in 0006, except for that, and that two a day is only about the ones added here: study from the calendar says
-- which chapters it's for now, and would use both up.
create or replace function fathom.plan_revision(chapter uuid, starts timestamptz) returns text
language plpgsql set search_path = '' as $$
declare r record; st fathom.settings; ends timestamptz; hit text; day date;
begin
  select v.*, c.subject_id, coalesce(c.revised_at, c.done_at) as since into r from fathom.revisions v join fathom.chapters c on c.id = v.chapter_id where v.chapter_id = plan_revision.chapter;
  if not found then raise exception 'Nobody has said how hard chapter % is yet, so it has no due day.', chapter; end if;
  if r.planned is not null then raise exception '% is already planned for %.', r.chapter, r.planned; end if;
  if starts < now() then raise exception 'That time has gone.'; end if;
  select * into st from fathom.settings where user_id = r.user_id;
  ends := starts + make_interval(mins => r.minutes);
  day := (starts at time zone st.timezone)::date;
  if day < r.due then raise exception '% isn''t due until %.', r.chapter, to_char(r.due, 'Dy DD Mon'); end if;
  -- Taken out of the plan is a no, so it isn't put straight back.
  if exists (select 1 from fathom.blocks b where r.chapter_id = any (b.chapter_ids) and b.created_at > r.since
      and (b.deleted_at is not null or b.status = 'let_go') and b.updated_at > now() - interval '3 days') then
    raise exception 'They took % out of the plan. Leave it a few days.', r.chapter;
  end if;
  if (select count(*) from fathom.blocks b join fathom.chapters c on c.id = b.chapter_id
      where b.user_id = r.user_id and b.external_id is null and b.deleted_at is null and b.status <> 'let_go' and c.done_at < b.created_at
        and (b.start_at at time zone st.timezone)::date = day) >= 2 then
    raise exception 'That day has two revisions already, and two is plenty.';
  end if;
  select x.title into hit from (
    select coalesce(nullif(b.title, ''), 'another block') as title, b.start_at, b.end_at from fathom.blocks b
    where b.user_id = r.user_id and b.deleted_at is null and b.status = 'planned'
    union all
    select e.title, e.start_at, e.end_at from fathom.calendar_events e where e.user_id = r.user_id and e.deleted_at is null and not e.all_day
  ) x where x.start_at < ends and x.end_at > starts limit 1;
  if hit is not null then raise exception 'That overlaps %.', hit using hint = 'select * from fathom.free_slots(date, date, minutes) lists the open times.'; end if;
  insert into fathom.blocks (user_id, subject_id, chapter_id, start_at, end_at) values (r.user_id, r.subject_id, r.chapter_id, starts, ends);
  return r.chapter || ' is planned for ' || to_char(starts at time zone st.timezone, 'Dy DD Mon HH24:MI') || '–' || to_char(ends at time zone st.timezone, 'HH24:MI') || '.';
end $$;

revoke all on fathom.revisions from public, anon, authenticated;
grant select on fathom.revisions to service_role;
revoke all on function fathom.plan_revision(uuid, timestamptz) from public, anon, authenticated;
grant execute on function fathom.plan_revision(uuid, timestamptz) to service_role;
