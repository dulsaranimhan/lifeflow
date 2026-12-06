# LifeFlow

**What should I do now?** — a daily decision assistant for university students.
LifeFlow looks at your tasks, deadlines and timetable and suggests what to do in
your next free window, including when to leave for your next event.

Built with Flutter (Android first), Supabase (Auth + Postgres), Riverpod and go_router.

## Setup

### 1. Create a Supabase project

1. Sign in at [supabase.com](https://supabase.com) and create a new project.
2. Go to **Project Settings → API** and copy the **Project URL** and the
   **anon / publishable key**.

### 2. Run the database migrations

In the Supabase dashboard open **SQL Editor** and run each file **in order**:

1. `supabase/migrations/0001_tables.sql` – tables
2. `supabase/migrations/0002_rls.sql` – Row Level Security policies
3. `supabase/migrations/0003_profile_trigger.sql` – creates a profile on sign-up
4. `supabase/migrations/0004_task_category_notes.sql` – task category and notes
5. `supabase/migrations/0005_recurring_events.sql` – weekly repeating events
6. `supabase/migrations/0006_focus_sessions.sql` – focus timer minutes
7. `supabase/migrations/0007_task_completed_at.sql` – when tasks were done (Insights)
8. `supabase/migrations/0008_profile_energy.sql` – morning person / night owl
9. `supabase/migrations/0009_subtasks.sql` – checklist steps inside tasks

> Tip: while developing you can turn off **Authentication → Providers → Email →
> Confirm email** so new accounts can log in straight away.

### Password reset link

In **Authentication → URL Configuration → Redirect URLs** add:

```
lk.ac.ruh.lifeflow://reset-password
```

"Forgot password?" emails a link to this address. Opening it on the phone
brings the user to the "Choose a new password" screen.

### Optional: demo data

To try the Home screen before the Tasks and Events screens are built, register
an account in the app, then open `supabase/seed_demo.sql`, change `demo_email`
to that account's email and run the script in the SQL Editor. It adds 5 sample
tasks and 2 events (dev only).

### 3. Configure the app

```bash
cp .env.example .env
```

Fill in `SUPABASE_URL` and `SUPABASE_ANON_KEY` in `.env`. The file is
git-ignored — never commit it. It must exist (even empty) because it is bundled
as an asset; with empty values the app shows a "Supabase is not configured" screen.

### 4. Run

```bash
flutter pub get
flutter run
```

Checks before committing:

```bash
flutter analyze
flutter test
```

## Maps and travel time

Maps, place search and travel time use free OpenStreetMap services, so there
is no API key:

- **Map tiles** – `tile.openstreetmap.org` (attribution shown on the map)
- **Place search** – Nominatim; it only searches when the user presses
  search (no search-as-you-type) and at most once a second
- **Travel time** – the public OSRM server (driving time from the phone's
  location to the event's map pin), cached for 15 minutes

If the phone's location or the server is not available, or the event has no
map pin, LifeFlow falls back to 20 minutes of travel. All requests send a
`LifeFlow/1.0` User-Agent as the usage policies ask.

## Project structure

```
lib/
  main.dart                 # loads .env, initialises Supabase, ProviderScope
  app.dart                  # MaterialApp.router
  core/
    models/                 # Profile, Task, Event, Recommendation
    router/                 # go_router + auth redirect
    theme/                  # Material 3 theme (navy / teal)
    widgets/                # bottom-nav shell
  features/
    auth/                   # login, register, AuthRepository
    home/                   # S02 Home – "What should I do now?"
    tasks/                  # S04 Tasks
    schedule/               # S07 Schedule
    settings/               # S08 Profile & settings
supabase/migrations/        # SQL to run in the Supabase SQL editor
```

## Team

For now Dulsara is building all screens and features in one stream, so the
app stays consistent with the UI references in `docs/ui/`. Follow-up work
(for example the real travel-time service) will be shared with Esandu and
Hirushi later.

Use small commits with
conventional messages (`feat(tasks): …`, `fix(auth): …`, `chore(db): …`).
