-- Asking for a plan to go over finished chapters again. The app sends how hard each one was and when it's time
-- (Core/Revision.swift), and the inbox adds how things stand now and how to plan them. Safe to run again.

alter table fathom.requests drop constraint if exists requests_wish_check;
alter table fathom.requests add constraint requests_wish_check check (wish in ('move_meal', 'move_study', 'decide', 'plan_revision'));

-- ── For the assistant ────────────────────────────────────────────────────────────────────────────────────────

-- The same view as in 0005. A request for a revision plan also lists its chapters as they are now, with their ids.
create or replace view fathom.inbox with (security_invoker = true) as
select r.id, to_char(r.created_at at time zone st.timezone, 'Dy DD Mon HH24:MI') as asked,
       r.message || case when r.wish = 'plan_revision' then
         E'\n\nitem_ids are chapters. How they stand now:\n' || coalesce((
           select string_agg('- ' || v.chapter || ' (' || v.subject || '), ' || coalesce(v.how_hard, 'medium') || ', due ' || to_char(v.due, 'Dy DD Mon') || ', ' || v.minutes || ' min, '
             || coalesce('already planned for ' || v.planned, 'chapter_id ' || v.chapter_id), E'\n' order by v.due, v.minutes desc, v.chapter_id)
           from fathom.revisions v where v.chapter_id = any (r.item_ids)), '- none of them are finished any more')
         || E'\nFor each one without a time, hardest first where two want the same day: find a time on its due day or soon after with fathom.free_slots(from_day, to_day, minutes), then select fathom.plan_revision(chapter_id, starts). It takes two a day at most, so spread them out. Then answer with the day and time each one got.'
       else '' end as message,
       r.wish, r.day, r.meal, r.item_ids,
       (select count(*) from fathom.clashes c where c.user_id = r.user_id and c.day = r.day and c.meal = r.meal) as still_clashing, r.created_at, r.user_id
from fathom.requests r join fathom.settings st on st.user_id = r.user_id
where r.status = 'open' and r.deleted_at is null
order by r.created_at;

revoke all on fathom.inbox from public, anon, authenticated;
grant select on fathom.inbox to service_role;
