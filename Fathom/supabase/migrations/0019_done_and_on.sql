-- One dive can go through several chapters: Done mid-dive goes on to the next without stopping. Each chapter is a session with the time
-- that went into it, so focused time and metres still add up. Safe to run again.
alter table fathom.sessions add column if not exists dive_seconds int check (dive_seconds >= 0);
comment on column fathom.sessions.dive_seconds is 'Only for dives that went through several chapters: how long the whole dive was, on the last one, and 0 on the ones before it. Written by the app only.';
