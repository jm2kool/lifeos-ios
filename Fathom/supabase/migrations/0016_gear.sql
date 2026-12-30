-- Gear: what they had on for a dive and what it did. Its metres are part of bonus_m already, so everything that adds up metres stays right.
-- Null for dives from before gear did anything. Safe to run again.

alter table fathom.sessions add column if not exists gear jsonb;
alter table fathom.sessions drop constraint if exists sessions_gear_check;
alter table fathom.sessions add constraint sessions_gear_check check (gear is null or jsonb_typeof(gear) = 'object');
comment on column fathom.sessions.gear is 'What they had on for this dive and what it added: {"worn": ["stardust"], "m": 18, "dollars": 3, "air": 2, "luck": 10}. m is in bonus_m already. Written by the app only.';
