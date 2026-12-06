-- Energy & focus: is the user a morning person or a night owl?
-- The recommendation engine suggests high-priority tasks in their
-- high-energy hours. Run in the Supabase SQL editor after 0007.

alter table public.profiles
  add column if not exists energy_type text not null default 'balanced'
    check (energy_type in ('morning', 'night', 'balanced'));
