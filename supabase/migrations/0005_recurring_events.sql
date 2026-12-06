-- Weekly repeating events (lectures, labs).
-- An event with repeat_weekly = true happens every week on the same weekday
-- and time as start_time, until repeat_until (inclusive, local date) or with
-- no end when repeat_until is null. The app works out each week's copy.
-- Run in the Supabase SQL editor after 0004.

alter table public.events
  add column if not exists repeat_weekly boolean not null default false,
  add column if not exists repeat_until date;

create index if not exists events_user_repeat_idx
  on public.events (user_id) where repeat_weekly;
