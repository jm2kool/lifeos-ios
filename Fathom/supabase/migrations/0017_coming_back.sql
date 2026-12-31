-- Why air went in or out, when it isn't a break: what leaked by staying up after one, a break that ran over for a good reason,
-- and the minute for coming back on time (Core/Air.swift). Null for breaks. Written by the app only. Safe to run again.

alter table fathom.air add column if not exists kind text;
alter table fathom.air add column if not exists reason text;
alter table fathom.air drop constraint if exists air_kind_check;
alter table fathom.air add constraint air_kind_check check (kind in ('late', 'excused', 'back'));
alter table fathom.air drop constraint if exists air_reason_check;
alter table fathom.air add constraint air_reason_check check (reason in ('family', 'food', 'unwell', 'other'));
comment on column fathom.air.kind is 'Null for a break saved or taken. late: leaked by staying up after one. excused: ran over for a good reason, so nothing leaked. back: came back on time.';
