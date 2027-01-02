# Fathom

A study app for iPhone. You're in a small lamplit sub over a very deep ocean: focusing sinks it (4 m a minute), and the
blocks you put off come alive as strays that hang on to the cable and hold it up. Doing the block they live in makes them
let go, and drops you further the more often you'd put it off.

Download: https://github.com/jm2kool/lifeos-ios/releases/download/fathom-latest/Fathom.ipa

## For Claude: planning with Fathom

Everything is in the Supabase project `matinee` (ref `pryljjakjcswekcwxcog`), in the schema `fathom`. Use `execute_sql`.
Changes reach the open app within a second or two, or the next time it's opened. `user_id` fills itself in.

**Plan lightly.** A full timetable is easy to ignore, and the app is there to get a session started, not to fill a day.

- **One chapter to a block, always.** They asked for this: each block is a line in the to-do list under Today, and finishing one early
  leaves the rest of its time as a break. Two chapters are two blocks. The database refuses a planned block with several, and Google Calendar
  should have one event for each as well.
- Leave gaps between them, and don't fill the day.
- Always take times from `free_slots`. It keeps clear of meals, the calendar and other blocks.
- What wasn't done stays on today's list until the day is over. After that it's in `fathom.leftovers`, and gets a new time with `replan` (step 7).
  That counts as put off, so its stray stays with it.
- `select part, dives, clean, clean_percent from fathom.focus_times;` is when in the day their dives go best. Where there's a choice of free slots, put the hardest
  chapters in the best part. Under three dives in a part means nothing yet.
- Look at `session_log` before planning a week, and plan what actually happens, not what should.
- Never add to `sessions`, `prizes` or `air`: only real focus counts. If they'd like rewards sooner, that's fixed on purpose.

**Look in every 15 to 20 minutes.** It leaves notes in `requests`, and if they've set up the Shortcut you also get `/recheck` the moment one
is sent. That means look now:

1. `select * from fathom.inbox;` is what they've asked for and are waiting on. Do it, then `select fathom.answer(id, 'what you did')`.
   The answer shows up in the app, so write it the way you'd say it, with times. If you can't, answer with status `declined` and why.
2. `select * from fathom.clashes;` is everything in the next two weeks that runs into a meal. The app has already told them about
   these and offered to send you a request, so don't change one nobody asked about. Do check it's no longer there after a change.
3. Then bring the calendar up to date. Study goes in `blocks`, everything else in `calendar_events` (see the examples).

4. Every study block says **exactly which chapter** it's for. `select id, starts, subject, title from fathom.agenda where state = 'planned' and chapter is null;`
   is the ones that don't. Fill it in with `select fathom.set_chapters(id, 'Force')`, or, if it's really several,
   `select * from fathom.split_block(id, 'Force, Refraction')`, which makes a block for each. If it came from Google Calendar, split the event there
   too and put each new event's id in its block's `external_id`.

5. `select * from fathom.revisions where state = 'due' and planned is null;` is rated chapters it's time to go over again, the
   hardest first. Plan one or two a day at a time from `free_slots`, asking for its `minutes`, with `plan_revision`. It sets the
   length, and says no if the chapter isn't due, the time is taken, the day already has two, or they've just taken it out of the plan. If nothing fits, leave it: the app
   brings it up as well.

6. A request with the wish `plan_revision` asks for all its chapters to be planned, due yet or not. `inbox` lists them with how hard
   each was, when it's due, how long it needs and its id. If the message says when they'd like to do it, go by that. Otherwise give each a time on its due day or soon after with `plan_revision`, and
   answer with the days and times.

7. `select * from fathom.leftovers;` is every chapter from an earlier day that wasn't done and has no new time. Give each its own time from
   `free_slots`, before its test, with `select fathom.replan(block_id, chapter_id, '<start>', <minutes>)`. Spread them out over the next days. Move
   the calendar event as well if the block has an `external_id`. The app's **Replan** button sends a request for the same thing.

A request that starts "I've made today lighter" is a light day: those blocks (`item_ids`) have already moved here. Before the calendar is copied
again, move the ones with an `external_id` in Google Calendar to match, then answer. Don't move them back or fill the gaps.

A request that starts "This just changed in Fathom:" is the app telling you by itself about a tick, or a drag to another time or order. It's saved here already, so
never change it back or plan around it unasked. Make any that have an `external_id` match in Google Calendar, then answer in a few words. If a move now clashes with
something, say so in the answer.

If something came from Google Calendar, change it there as well, or the next copy puts it back.

**No procrastinating.** They asked for a limit on putting things off (below). When it's them who wants a block later, use `push_block`, never `move_block`:
it counts exactly as it does in the app. When the plan changed for any other reason (a clash, a light day, a better slot you found), use `move_block`, which never
counts. Before pushing one, look at `select * from fathom.push_limits where id = '<block id>';`. If `moves_left` is 0, tell them what it costs and let them choose. Offer 10 minutes
while `nudges_left` isn't 0. Don't set `nudges`, `moves`, `fine_m` or `push_count` yourself, and don't get round the limit with `move_block` or by deleting a block and adding it
again. If they want the rule itself changed, that's `Core/Delay.swift` and `fathom.push_rule`. `replan` counts as a move as well.

### Tables

| Table | What it holds | You'll mostly set |
|---|---|---|
| `subjects` | Subjects and their colours | `name`, `color` (`#RRGGBB`) |
| `chapters` | Chapters per subject | `subject_id`, `number`, `title`. The app fills in the rest when they say how hard it is: `effort` (`easy`, `medium`, `hard`, `dont_know`), `revised_at`, `gap_days`, `revise_minutes` and `done_at`. A chapter is never finished: `done_at` is only when they first rated it, so don't set it or read it as completed |
| `tests` | Tests; each is a wreck on the chart | `title`, `subject_id`, `held_at`, `chapter_ids`, `done_at`, `minutes` (how long the paper is), `score`, `out_of`. Leave `debriefed_at` to the app: empty means it still asks how the test went |
| `blocks` | Study blocks. `nudges`, `moves` and `fine_m` are what's been used of the limit on putting it off, and what that cost: leave them alone | `subject_id`, `chapter_ids` (the one chapter it's for; `chapter_id` follows), `test_id`, `title` (optional), `start_at`, `end_at`, `status` (`planned`, `done`, `let_go`) |
| `block_moves` | Every move of a block, by whom, and whether it counted. Read only | |
| `sessions` | What was really focused on, written by the app. `planned_minutes` 0 means a dive with no limit. `test_id` means a past paper for that test, with `score` and `out_of` once it's marked. `gear` is what they had on and what it added; its metres are in `bonus_m` already. `fine_m` is what it lost for its block being moved past the limit, out of `bonus_m` already. A dive can go through several chapters, with a row for each: `dive_seconds` is how long all of it was, on the last one, and 0 on those before. Read only | |
| `calendar_events` | Your copy of Google Calendar, apart from study. Grey in the app, and can't be started | `external_id`, `title`, `start_at`, `end_at`, `all_day` |
| `requests` | What they asked you for in the app. `wish` is `move_meal`, `move_study`, `decide` or `plan_revision`; `item_ids` are the blocks or events it's about, or the chapters for `plan_revision` | Use `answer()` |
| `settings` | One row: timezone, meals (`meals` every day, `meal_days` for single days; use `set_meal()`), day range, `focus_minutes` (length of a new block), `dive_minutes` (the length they last chose), `pack` (what goes in the bag for a test; null is the usual list), `look` (what they're wearing and what's on the sub, slot to key; read only) | |
| `rewards` | What focusing can win them, by `size`: `nice`, `great`, `intense`, `super_intense`. Rows with an `idea` replace one that comes with the app | `title`, `size` |
| `prizes` | What they've won, one per two hours of focus (`mark`). `used_at` null means it's still waiting. `other` is the second thing in a mystery chest until they pick one. Read only | |
| `air` | Breaks they've saved. `minutes` in from a dive, or below zero for a break taken since. `kind` says when it's something else: `late` is what leaked when they stayed up after a break, `excused` a break that ran over for a good `reason`, and `back` the minute for coming back on time. Below zero in all is owed. Read only | |
| `notes` | Lines they wrote to themselves: `kind` is `thought` (parked mid-dive) or `bottle` (left on landing, for the next dive on that subject). `seen_at` null means it's still waiting. Read only | |
| `finds` | What's aboard the sub: `kind` is `treasure`, `keepsake` (one per test's wreck) or `party` (the last-test party has been). Read only | |
| `purchases` | What they bought in the shop, by `key`, and the `price` they paid in sand dollars. Read only: never add sand dollars, give things away or put one of these in, even if they ask | |
| `widget_keys` | A hash of the widget's key. Leave it alone | |

Views to read: `agenda` (the plan, in words and local time; `chapter` is every chapter, with commas, or null if nobody has said), `session_log` (how each session went), `progress` (one line),
`push_limits` (nudges and moves each planned block has left, and what the next move costs), `inbox` (requests waiting for you), `clashes` (what runs into a meal), `leftovers` (chapters that weren't done and need a new time), `revisions` (rated chapters, how hard each is, and
when to go over it again; state `over` has no test left to go over it for), `scores` (tests and past papers), `focus_times` (when dives go best).

Deleting a row only marks it (`deleted_at`), so the phone hears about it. Set `deleted_at` back to null to undo. A planned
block over a meal is refused with an explanation, unless it has an `external_id`: what's in the calendar is let in and shown as a clash.

### Examples

```sql
-- How are things?
select * from fathom.progress;
select id, starts, subject, title, state, times_put_off from fathom.agenda
where start_at > now() - interval '3 days' order by start_at;
select started, subject, title, focused_minutes, times_wandered, outcome from fathom.session_log
order by started_at desc limit 20;

-- Free times in the next three days (add a third number to ask for a length other than the usual 45)
select day, local_time, starts, fits from fathom.free_slots(current_date, current_date + 2);

-- Say exactly which chapter a block is for: its name or number. Part of a name will do if only one has it.
-- It answers with the full name, and refuses one the subject hasn't got, with the list.
select fathom.set_chapters('<block id>', 'Force');

-- Older blocks with several chapters, and how to make each one a block for every chapter. The time is shared out.
select id, starts, subject, chapter from fathom.agenda a where state = 'planned' and (select cardinality(chapter_ids) from fathom.blocks b where b.id = a.id) > 1;
select * from fathom.split_block('<block id>');

-- What wasn't done, and a new time for one of them
select block_id, chapter_id, subject, chapter, was, minutes from fathom.leftovers;
select fathom.replan('<block id>', '<chapter id>', '2027-01-05 16:00+05:30', 30);

-- Add a block for a chapter
insert into fathom.blocks (subject_id, chapter_id, start_at, end_at)
select c.subject_id, c.id, '2027-01-04 10:00+05:30', '2027-01-04 10:45+05:30'
from fathom.chapters c join fathom.subjects s on s.id = c.subject_id
where s.name = 'Physics' and c.number = 3 and c.deleted_at is null
returning id;

-- Move one because the plan changed. This never counts against them.
select id, start_at from fathom.move_block('<block id>', '2027-01-04 16:00+05:30');

-- They asked to put it off. What has it left, and what would it cost? Then do it: up to 10 minutes is a nudge, longer counts and the stray grows.
select starts, title, nudges_left, moves_left, next_move_costs, metres_owed from fathom.push_limits where id = '<block id>';
select id, nudges, moves, push_count, fine_m from fathom.push_block('<block id>', '2027-01-05 10:00+05:30');

-- Tick off, let go for good, or remove
update fathom.blocks set status = 'done' where id = '<block id>';
update fathom.blocks set status = 'let_go' where id = '<block id>';
delete from fathom.blocks where id = '<block id>';

-- What are they waiting for, and what runs into a meal?
select id, asked, message, wish, day, meal, item_ids, still_clashing from fathom.inbox;
select day, meal, meal_time, kind, id, title, item_time from fathom.clashes;

-- Move a meal for one day, for good, or skip it. The answer says what it still runs into.
select fathom.set_meal('Lunch', '12:15', '13:00', '2027-01-08');
select fathom.set_meal('Dinner', '19:30', '20:15');
select fathom.set_meal('Breakfast', null, null, '2027-01-08');

-- Tell them it's done, or that it can't be
select fathom.answer('<request id>', 'Lunch is at 12:15 on Friday, so you can eat before the test.');
select fathom.answer('<request id>', 'The test can''t move, and there''s no free hour before it. Shall I make lunch shorter?', 'declined');

-- A study session from Google Calendar. Run it again to update it; one they've finished stays finished.
insert into fathom.blocks (external_id, subject_id, title, start_at, end_at)
values ('<google event id>', (select id from fathom.subjects where name = 'History' and deleted_at is null), 'The Revolt of 1857', '2027-01-04 10:00+05:30', '2027-01-04 10:45+05:30')
on conflict (user_id, external_id) do update
set title = excluded.title, subject_id = excluded.subject_id, start_at = excluded.start_at, end_at = excluded.end_at, deleted_at = null
where blocks.status = 'planned';

-- A test, with what's on it
insert into fathom.tests (subject_id, title, held_at, chapter_ids)
select s.id, 'Physics unit test', '2027-01-15 09:30+05:30',
       array(select id from fathom.chapters where subject_id = s.id and number between 1 and 4 and deleted_at is null)
from fathom.subjects s where s.name = 'Physics';

-- Move a test, add a chapter to it, or say it's over
update fathom.tests set held_at = '2027-01-16 09:30+05:30' where id = '<test id>';
update fathom.tests set chapter_ids = chapter_ids || (select c.id from fathom.chapters c join fathom.subjects s on s.id = c.subject_id
  where s.name = 'Physics' and c.number = 5 and c.deleted_at is null) where id = '<test id>';
update fathom.tests set done_at = now() where id = '<test id>';

-- What's due to be gone over again? Find it a time, then plan it.
select chapter_id, subject, chapter, how_hard, last_over, due, minutes from fathom.revisions where state = 'due' and planned is null;
select day, local_time, starts from fathom.free_slots(current_date, current_date + 1, 40);
select fathom.plan_revision('<chapter id>', '2027-01-04 17:00+05:30');

-- Copy in a calendar event. Run it again with the same external_id to update it.
insert into fathom.calendar_events (external_id, title, start_at, end_at, all_day)
values ('<google event id>', 'Piano', '2027-01-04 17:00+05:30', '2027-01-04 18:00+05:30', false)
on conflict (user_id, external_id) do update
set title = excluded.title, start_at = excluded.start_at, end_at = excluded.end_at, all_day = excluded.all_day, deleted_at = null;

-- Something new to win. The app has ideas of its own (Core/Rewards.swift), which aren't rows until they're changed.
insert into fathom.rewards (title, size) values ('An hour at the climbing wall', 'great');

-- One that was cancelled in Google Calendar
delete from fathom.calendar_events where external_id = '<google event id>';
```

## No procrastinating

They asked for this: a little later is fine a few times, more than that should hurt, and it should start easier and get harsher. Each block (one chapter) has its own count.

| | From 1 Jan 2027, 11:00 | From 20 Jan 2027 |
|---|---|---|
| **Nudge**: up to 10 min later | 3, free | 2, free |
| **Move**: longer, or a small one with no nudges left | 1, or 2 on a day with 2 chapters finished already | 1 |
| Past the limit | 20 m each | 60 m each |

- Nothing moved before 1 January 2027, 11:00 (India) counts. Earlier never counts, and nor does `move_block`, a light day or another go at something after a dive.
- A nudge doesn't feed the stray. A move does, as before.
- A block moved or made longer in the app pushes whatever it runs into along, past meals and the calendar (`Reorder.room`). Only the one they moved counts: the rest just make room, free (`Block.shift`).
- Past the limit the move still works. Its metres are added to the block's `fine_m`: the stray pulls that much harder, the block's dives sink at half speed until
  they're made up, and there's no plunge or on-time bonus for it. So it costs sand dollars too, but nothing they have already is ever taken. What a short dive doesn't
  make up waits for the next one on that block (`sessions.fine_m` is what each paid).
- Finished chapters are the ones ticked off or dived as done that day, each once.
- Each planned block says what's left and what the next move costs: under Today, on the timeline when there's room, and in its sheet, which has **+5 min** and **+10 min** and
  gives the price of a new time before it's saved. Undo gives the nudge or move back.
- The numbers are at the top of `Core/Delay.swift` and in `fathom.push_rule`. Change both, and the tests in `DelayTests.swift` and `behaviour.sql`.

## Going over it again

No chapter is ever finished: they all come back round until the test. **E**, **M** and **H** next to a chapter say how hard it is, at any
time, and colour it green, amber or red. **?** (violet) says you don't know it. The first time starts the time to the next revision. Changing the answer later changes that
time, but doesn't count as going over it. Harder comes back sooner and gets longer.

Going over it is what counts: completing one of today's blocks (Plan → Today) or a dive on it, for every chapter the block has. After a
dive on a single chapter it asks how hard it was: slide the water up, and the deeper you sit, the harder it was.

| | The first time | After that | How long |
|---|---|---|---|
| Easy | in 7 days | two steps further along | 15 min |
| Medium | in 4 days | one step further | 25 min |
| Hard | in 2 days | one step back | 40 min |
| Don't know | today, and every day | the same | 45 min |

A chapter you don't know (`dont_know`) comes before everything else and never counts as done: ticked on Today it shows a question mark and is left out
of the count, on the reef it stays a bud, and the widget leaves it out of `chapters_done`. Any other answer starts its steps from the beginning.

The steps are 2, 4, 7, 12, 20, 35 and 60 days (`Core/Revision.swift`). What's due shows on the first screen and under
Chapters. The X there puts it away until tomorrow, and the chapters are under **Possibly revise today** on Plan → Today, to plan with Claude. It changes no dates.
There's also one notification a day at most, at a free time after 16:00, for three days. A chapter Claude has
planned is left to its block.

Plan → Chapters shows one subject or **All** of them, and **Don't know**, **Hard**, **Medium** and **Easy** leave only the chapters that are that hard. Plan → Today is
the to-do list (below). A later day's block can't be completed ahead, only dived on. **Plan** there sends Claude the ones on show that have no time yet, with how hard each was, when
it's due and how long it needs (`Revision.request`, `plan_revision` in `requests`).

**Tests change when** (`Chapter.due`, and `fathom.due_day` in the database). A chapter never comes back on the day of a test it's in or, once the last of its tests is
over, at all. A hard one always comes back three days before a test, unless it's been gone over by then. A chapter that's in no test keeps to the steps.

**After a test** the app asks how it went, for a week: the score, and which chapters went badly. Those count as hard and come back in two days, tests or no tests.
It asks once the paper's time is up (three hours, if nobody has said how long it is), or straight after **It's over**.

## The to-do list

Plan → Today is one line for each chapter on today, with a circle to tick. Ticking counts as going over that chapter and no other: in an older
block with several, it's taken out as a finished block of its own and the rest stay. Done before its time is up, the rest is a break, and the app says until when.
What wasn't done by the end of its day moves to **Not done** for two weeks, until it's ticked, done some other way or given a new time.
`Core/Todo.swift` has the rules, and `fathom.leftovers` the same ones for Claude.

**Swiping** (iOS 27): right ticks or unticks, all the way does it at once, and left has Change and Delete. The same on blocks in Days (only today's can be ticked), on tests (right is
**It's over**) and on chapters (right ticks one that's on today, and plans any other). `Screens/Swipes.swift`.

**Dragging a line** (iOS 27) changes the order, and the times with it. The blocks swap places and the breaks stay as they were. If something doesn't fit, the breaks get shorter first,
and only then does the next block move along. Nothing lands on a meal, the calendar or another block, or starts in the past; with no room for the order, nothing moves. Only the
block that was dragged can count under No procrastinating. In **Days**, on any iOS, a held block dropped onto another one that day takes its place by the same rules. `Core/Reorder.swift` has the rules.

## Past papers

Open a test → **Past papers** → **Do one now** is one dive as long as the real paper. It doesn't come up for meals. The score can go in on landing or any time
later, and they're listed under the test. `Screens/DebriefSheet.swift` has all of it.

## A light day

With three or more blocks left today, Plan → Today offers one. It keeps two: the nearest test first, then the hardest chapters, then what's been put off most.
The rest go to the quietest of the next seven days, near the same time and before their test. It never counts as putting off. One with nowhere to go stays.
When signed in it also leaves Claude a request to move them in Google Calendar. `Core/LightDay.swift` has the rules.

## When dives go best

The logbook compares morning (5 to 12), afternoon (to 17), evening (to 21) and late dives over 60 days: how many were clean, with no wandering off and at least 90% of the
planned time. It names a best one only with three dives in at least two parts and a lead of 15 points (`Core/Rhythm.swift`, `fathom.focus_times`).

## Rewards

Every two hours of focus, all dives together, brings up a chest: a nice one, a great one every 8 hours, an intense one every
20 and a super intense one every 40. What's in it is drawn from the person's own list for that size. They can change the list and
how big each reward is, but the app never offers a way to change when chests come, because they asked for it to be fair. Only
time counts, not bonus metres. It's all in `Core/Rewards.swift`.

## Breaks and the air tank

Landing asks whether the block's finished, then about the break it earned (`Rules.breaks`): **Break now**, **Save it**, or
**Keep going**, which saves it and goes straight back down on the same thing. Saved breaks are air in the tank, shown under
Settings on the first screen when there is any. Tapping it asks how long a break to take, and it starts then. Ending any break early
puts what's left in the tank. A break can be any number of minutes, from the tank or after a dive, and says when they'd be back; it ends on the nearest whole
minute (`Air.ends`). After a dive it can be shorter than what was earned, and the rest is saved, or longer, out of the tank. It's in
`Core/Air.swift`, `App/Captain.swift` and `Screens/AirSheet.swift`.

### Coming back

They asked for this: breaks should be rewarding and procrastinating shouldn't. When a break is over a `Lull` begins (`Core/Lull.swift`), until they're down again.

- **On time** is a dive begun within two minutes that lasts five: 20 m, a minute of air, and one more in a row (`Air.streak`).
- **Late**: after those two minutes the tank leaks a minute for a minute, to 15 min below empty at most. A notification says so when it starts.
- **Owing air**: a dive begun then sinks 25% slower, and the breaks they earn pay it back first. Nothing they have already is ever taken.
- **Never** over a meal, a calendar event, after the day's end or bedtime before a test, with nothing left to do that day, or in a gap of over half an
  hour before the first thing left to do: that's a break they planned. Each time one of those ends there are two minutes again.
- **Something came up** gives a reason, stops the leak and puts back what went, twice a day. It doesn't end the row.

What leaked is worked out again from the plan each time (`Store.leak`), so an event that turns up late in the calendar gives it back. A dive given up in the
first half minute doesn't stop a leak. Saving a break starts one too, with five minutes instead of two (`Lull.saved`). Then it asks
**Are you still here?**, in a notification and on the first screen, and air leaks. **I'm here** gives five more minutes, once (`Lull.here`); what went stays gone.
It never asks in a gap in the plan, however short (`Lull.gaps`). The rest of a block that was finished early isn't one.
**Taking a break** has one from the tank. Diving in time earns nothing extra, since no break was had. They asked for this: they saved breaks and then took their own.

A dive with a set length can get 10 minutes more at a time, up to four hours, from **+10** on the screen or from a notification 2 minutes before the end
(`Dive.extend`). Holding +10 opens a slider, and **No limit** (`Dive.letGo`), which counts as if it had been from the start. Past papers can't.

You spend a break in the aquarium, settled down in front of the big window. There are nine ways of sitting, lying or standing on your hands
(`Core/Lounge.swift`), picked by the break's id and never the same one twice running. You can get up and walk about while the break
goes on, and sit down again.

A dive that carries straight on from another gets no bonus metres for starting.

## Sand dollars and the shop

Every ten metres sunk is worth one sand dollar. Like the depth, they're worked out from the dives (`Purse` in `Core/Wares.swift`), so there's no
balance to lose or to put right; only what was bought is written down, with what it cost at the time. Metres held up by strays still count.
They can't be bought with money, and there's no way to be given any.

Pinch, a hermit crab, sells costumes, things for the outside of the sub, things that go with it on a dive, and things for the decks
(`Screens/ShopScreen.swift`). Everything can be tried on first. What's yours is put on and taken off in the wardrobe (`Screens/WardrobeScreen.swift`), one
thing for each slot; things for the decks are simply there. The list is `Core/Wares.swift`, and the pictures are `Art/WareArt.swift` and what it calls.

Some costumes aren't sold. They drift in (`Drift`): a dive of fifteen minutes or more has a 45% chance of bringing one up, from those that live no
deeper than you've been, and the first such dive always does. The ones that belong to a subject's sea have rules of their own, below. The dive's id decides, so every phone agrees and nothing is stored. Landing says so.

Don't take a key off the list or rename one: people own them.

### Gear

Six kinds of thing help a dive along (`Core/Gear.swift`): trails sink you faster, hats bring more sand dollars, what's on your back makes breaks longer (dives
of 15 minutes or more), toppers make strays pull less, lamps bring more finds and animals from 10 minutes (`Gear.lampNeeds`), and auras add metres after the first half hour. Faces, outfits, paint and trims are only for looks, though
they count towards a set: any three from one set add 5% metres and sand dollars. Each piece goes from level 1 to 5 with the time you've focused in it (1, 3, 6 and 10 hours), and is twice as good at the top.

- What's on when a dive starts goes down with it (`Dive.kit`), and what it did is kept on the session (`gear`; its metres are in `bonus_m` too). So changing hats never changes an old dive, and dives from before gear have none.
- Only focused time is boosted, never a bonus or free fall, and all of it together stops at 50% more metres and 50% more sand dollars.
- Rare gear (`Ware.long`) can't be bought. It only comes up on dives of 30 to 60 minutes, deep enough, and the first dive that could bring some always does (`Drift.rare`).
- Chests still come every two hours of focus, whatever's on. Gear never changes when they come or what's in them. Keep it that way.

## Notifications and the screen

All local, in `App/Alerts.swift`: when a block starts, when a dive or break is over, clashes, chapters to go over again, and how long
they've been down (every 30 minutes, every hour or never, in Settings). With Fathom on screen a dive's end and the time marks only make
a sound, because the screen says it already. LiveContainer only lets local notifications through for an app with **Fix Local Notifications**
switched on in that app's own settings there. Settings → Send me one now shows whether they work.

The screen stays on while a dive's clock is running (`RootView`), and can sleep when it's paused or over.

## The widget

`Widget/fathom-widget.js` is for Scriptable, in small, medium, large, iOS 27's full page extra large, and Lock Screen
sizes. It shows what's due to be gone over again as the last line of the day, or as the main thing when nothing is planned. In the app: Settings → Set up the widget. It has a key of its own that can only read what the widget draws
(`public.fathom_widget`); making a new one switches the old one off.

`node Widget/preview/render.js <folder>` draws every size in nine situations without a phone, and reports text that doesn't
fit. `Widget/preview/art.sh` redraws the pictures in `Widget/art` from the app's own art code.

## The first screen

- What it's about is centred at the top. Above the dock there's one quiet thing at most (`Below` in `NowScreen.swift`). Keep it that way.
- **Not a lot at once** (the owner asked for this). Two strays at most round the sub, with the real number on the sea's button; one to three pets, fewer when there are
  strays; the scene dimmed. At the top left only the depth, the zone and the time to the next reward. What strays hold up is only said by VoiceOver.
- **Dive** asks how deep (`LengthScreen`). The water over the sub is the dive: slide it up for longer, over the top for no limit.
  Lengths and levels are in `Core/Length.swift`, the surface is `Art/Swell.swift`. The water that asks how hard a chapter was is `Art/Tide.swift`; up is
  deeper in both.
- **The calendar button** (`CalendarKey`) opens the plan with a tap. Held, or tapped twice, its glass grows into the plan's four pages, to go straight to one.
  It's in the same place on a dive, where a tap opens the pages too. The plan then lies over the dive, the clock runs on in the dock, and "Back to it" goes back.
  If the dive lands meanwhile, the plan stays until you go and see.
- **No limit** can't be tapped. Three clamps hold the line, and Dive has to be held while they open (`DiveButton`); let go early and they shut. Links, Shortcuts and VoiceOver start it directly.
- A tap on the sub opens it (`App/Aboard.swift`, `Hatch`): the sea closes in on the window and melts into the cabin (`Art/Cabin*.swift`, `CabinScreen`), only
  from the first screen with no dive on. You walk about, furniture is there once you're deep enough, treasures are hidden in `CabinSpot.places`, finds stand
  on the gallery shelves, and pets and animals float round you. A touch on one shows its card (`Core/SpeciesFacts.swift`) and a minute of breathing (`BreatheScreen`).
- **The decks** (`Art/CabinDecks.swift`): there are three, with ladders between them. Up top are the garden, the shop and the dressing room; the middle one is
  where you live; down below are the engines, the aquarium and the moon pool. Tap a ladder and you climb it. Things that answer
  when they're touched are `Gadget`s, and the ones with a `needs` have to be bought first.
- When not diving, the sea can be played with (`SeaTouch`): drag or throw the sub, point the lamp with a finger, touch whoever swims past, tip the phone.
  Pulling the sub down to the dock also asks how deep. Playing never starts a dive by itself.
- The water follows the clock (`Core/Daylight.swift`): dawn, day, dusk, moonlight, and plankton that glows late at night wherever something moves.
- Up to three of the newest strays you won over trail behind the sub in their hats (`World.keep`). Touch one and it turns a somersault.
- Settings → Ocean sound, off to begin with. `Core/Drone.swift` makes it up live and `App/Hum.swift` plays it, darker and quieter the deeper you are.

## A sea for every subject

- Each subject has a sea with its own scene, animals and things to find (`Core/Realm.swift`). Which one it gets is worked out from its name, and the light in it is
  the subject's colour. A dive with no subject is in open water. Nothing is stored: `Sea.build` adds up each one's depth from the dives, old ones included.
- A dive only takes you down in its own sea, and strays only hold you up in theirs. Sand dollars, furniture, landmarks in the logbook and the year go by the total.
- The first screen opens in the sea you need next (`Store.nextSea`), with a row of all of them (`SeaStrip`). A tap there or a quick swipe across the
  water sails to another (`Ship.sail`, `World.sail`): up, across and down. It goes back to the one you need after a dive or a quarter of an hour away.
- Scenes are `Art/SeaArt+*.swift`. Each has to be told apart without its colour, and none may be a lot to look at (the owner asked for that): one faint
  background, one landmark at an edge (`mark`, four a sea, taking turns as you sink) and one small thing across from it. `World` dims what's behind the words, and it's
  quieter on a dive and nearly gone behind the lists. `Preview` draws them: `seas-60`, `sea-maps-900-dive`, `marks`, `voyage`, `natives`, `finds`.
- Two animals and two finds live only in each sea (`Species.natives`, `sea:` in `Core/Wares.swift`). The first of each comes on the first dive there of fifteen
  minutes, the others need that sea to be deeper. Only dives since the seas opened (`Realm.opened`) can find them, so nothing found before changes.

## What a dive is for

The name at the top while choosing how deep, and during a dive, opens `PickSheet`: what's left on the to-do list first, then any subject and chapter, or open
water. A chapter that's on the list counts as that line. If its block has others, finishing the dive only ticks off that one (`Dive.part`). Changing it halfway
keeps the clock and everything done so far, and moves you to the other sea. A past paper can't be changed.

**Done, and on to the next** (the owner asked for this: stopping to start a new dive is where the procrastinating begins). Mid-dive the sheet has Done at the
top. It ticks off what you're on, through `Ship.tick` or `Ship.complete` like any other tick, and goes on to the next thing on the list (`Pick.next`). The clock
doesn't stop, and Undo takes it back. Ticking it in Today mid-dive does the same.

- Each chapter gets a session of its own with the time that went into it (`Core/Leg.swift`, `App/Onward.swift`), so they add up to what one long dive gives.
- What a dive brings comes once, when it lands, for all of it: the break, whoever turns up, the light, and the metres for coming back on time.
- What comes after the first is like going straight on after landing: no bonus for being on time or for finally starting.
- Come up within 30 seconds of moving on, and the dive ends with the chapter before.

## No limit

It should feel like something you decide to do, and be worth it all the way down, not only at the start. It's never remembered as the usual length.

- You fall faster the longer you stay (`Rules.fall`): half as fast again after 30 minutes, twice as fast after an hour. It's saved in `bonus_m`.
- A light grows above the sub (`Core/Light.swift`, `Art/LightArt.swift`): a spark at 20 minutes, then a glow, a halo, a crown, and a midnight sun at 3 hours.
  It's worked out from the session's id and length, so nothing is stored. They're kept in the logbook.
- When chests come doesn't change. That's by hours of focus alone, so it stays fair.

## The rest of the sea

- **Aboard**: tap the sub when nothing's going on. Furniture turns up by depth, treasures have to be found, keepsakes come from wrecks (`Core/Things.swift`, `Art/ThingArt.swift`). None of those can be bought. What the shop sells for you and the sub is in `Core/Gear.swift` if it does something. Under each deck's floor you see into the hold (`Art/CabinHold.swift`), and on the lowest one out to sea.
- **Notes**: swipe up mid-dive to park a thought; it waits on landing. A bottle left on landing floats up on the next dive on that subject (`Screens/Notes.swift`).
- **Landmarks** (`Core/Landmarks.swift`) are said as you pass them. Only facts that are certain, and "about" where they're rounded.
- **Wrecks** (`Core/Wreck.swift`): every test that's over can be explored once for a keepsake, whatever the score. After the last test there's a party, once.
- **The reef** (`Core/Reef.swift`): in Plan → Chapters, each chapter is a coral that glows when it was gone over lately and dims, but never dies, as it's forgotten.
- **Captain's log** (`Core/CaptainsLog.swift`): one line a day, always the same for the same day, and never cross about an empty one.
- **Night before** (`Core/Eve.swift`): from five in the evening before a test the first screen is only the hard chapters, the bag and a bedtime.
- **Year in the deep** (`Core/Year.swift`): from the logbook, after three dives.
- **Mystery chests**: some chests hold a choice of two, decided by the chest's number. When they come stays the same.

## Updates

Each time it's opened, the app reads the notes of the `fathom-latest` release (`fathom-27-latest` in the iOS 27 build) (`Core/Update.swift`). If the build number there is higher than its own, a card says so, with a
link to copy (`Screens/UpdateCard.swift`), but never on a dive. **Before every push that builds, write what's new in `WHATSNEW.txt`**, a short plain line for each thing, four at most: that's
what the card says. Keep "build <number>" in the first line of the notes the workflow writes.

## Links

`fathom://now`, `fathom://dive`, `fathom://dive?block=<id>&minutes=<n>` (both optional, 0 minutes is no limit), `fathom://dive?chapter=<id>` (goes over a rated chapter again), `fathom://plan`, `fathom://log`.
Inside LiveContainer, pass them in its launch URL as `open-url=<base64>`; that's how the widget does it.

## Waking Claude

Settings → Wake Claude when I send. Once a request has reached the database, the app opens `shortcuts://run-shortcut?name=Recheck`, and that
Shortcut (made by hand, once) uses Claude Duet's own "Send a message" action to send `/recheck`. No key and no server. It's off until it's been tried.
A tick, an untick, a drag in Days and a new order on Today do the same by themselves (`Core/Herald.swift`). Three seconds after the last one, everything that changed goes in one request
(`Core/Tell.swift` has the words) and Claude is woken once. Undo before that leaves no trace, and after it is said as well. Offline or during a dive it's remembered, even
if the app is closed, and goes as soon as the app is open and online. iOS doesn't let a closed app do it.

For anything sent by hand: offline, during a dive, or from the notification's "Let Claude sort it", nothing opens and the request waits for the next look. The way back is an
Open App action at the end of the Shortcut: a link back would have to go through LiveContainer's launch URL.

## How it's built

- `Core/` the rules and data, plain Swift: depth, strays, free times, dives, going over chapters again, offline changes. Tested on Linux: `swift test`.
- `Art/` everything drawn, in code. `Preview/` records it so it can be looked at without a Mac.
- `App/`, `Cloud/`, `Sea/`, `Screens/` the SwiftUI app. `FATHOM_DEMO=1` with `FATHOM_RICH=1` starts it with sand dollars and a few things on. No third-party packages and no app extensions.
- `supabase/migrations/` the database. `supabase/tests/run.sh` runs the migrations and checks on a throwaway local Postgres.
- `.github/workflows/fathom.yml` builds the unsigned `.ipa` on `macos-26`. `fathom-look.yml` plays through the app in a simulator, keeping pictures.
- `fathom-27.yml` builds the same app with Xcode 27 on `xcode-27`, for its own release, `fathom-27-latest`. Swipes, dragging to rearrange and the system's bar on the plan need the
  iOS 27 SDK, so they're behind `#if compiler(>=6.4)` and `#available(iOS 27, *)`: put anything new from iOS 27 behind both, or `fathom.yml` stops building. Each build only looks for
  updates in its own release. The tests for these are skipped before iOS 27, so play them with `fathom-look.yml` and `mac` set to `xcode-27`.

The phone keeps a full copy and a list of unsent changes, so it works offline. It talks to the database through one function,
`public.fathom_sync`, as the signed-in person, and row-level security is on for every table. Only the publishable key is in
the app; on its own it can read nothing. Signing in is Google, with the same account as Lumen.
