-- Subtasks: checklist steps inside a task.
-- Run in the Supabase SQL editor after 0008.

create table if not exists public.subtasks (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null default auth.uid() references auth.users (id) on delete cascade,
  task_id    uuid not null references public.tasks (id) on delete cascade,
  title      text not null check (char_length(title) between 1 and 200),
  done       boolean not null default false,
  position   integer not null default 0,
  created_at timestamptz not null default now()
);

create index if not exists subtasks_task_position_idx
  on public.subtasks (task_id, position);

alter table public.subtasks enable row level security;

drop policy if exists "own rows" on public.subtasks;
create policy "own rows" on public.subtasks
  for all to authenticated
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);
