-- When a task was marked done, for the Insights tab ("on time" share).
-- Run in the Supabase SQL editor after 0006.

alter table public.tasks
  add column if not exists completed_at timestamptz;

-- Best guess for tasks that were already done.
update public.tasks
   set completed_at = updated_at
 where status = 'done' and completed_at is null;

create index if not exists tasks_user_completed_idx
  on public.tasks (user_id, completed_at);
