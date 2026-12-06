-- Focus timer: one row per focus block the user finishes or stops early.
-- Run in the Supabase SQL editor after 0005.

create table if not exists public.focus_sessions (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null default auth.uid() references auth.users (id) on delete cascade,
  task_id    uuid references public.tasks (id) on delete set null,
  started_at timestamptz not null,
  minutes    integer not null check (minutes > 0 and minutes <= 180),
  created_at timestamptz not null default now()
);

create index if not exists focus_sessions_user_started_idx
  on public.focus_sessions (user_id, started_at);

alter table public.focus_sessions enable row level security;

drop policy if exists "own rows" on public.focus_sessions;
create policy "own rows" on public.focus_sessions
  for all to authenticated
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);
