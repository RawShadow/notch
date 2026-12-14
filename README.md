# Notch

Notch is a personal study planner that runs in the browser on a laptop or phone. The name comes from the notches of a tally: four strokes and a slash for every five things done.

- **Timetable**: add each class once with its days and times; it repeats every week. Exams and one-off sessions too.
- **To-do**: tasks for today, this week or this month, with progress, streaks and a focus timer.
- **Notes**: class pointers and assignments with an importance level, subject, type and deadline. Type them the way you'd message yourself: `DBMS assignment 3 #DBMS @fri !!`.
- **Subjects**: attendance against your target, a "Can I skip?" check, syllabus topics and exam countdowns.

## How it works

It's a single static page (`index.html`) with no build step. Data is stored in [Supabase](https://supabase.com): you sign in with an email and password, and each account can only read and write its own rows (row level security). Changes show up live on your other devices.

- `supabase/migrations/` has the database schema: one `items` table plus an `item_patch` function that merges partial updates.
- `sw.js` and `manifest.webmanifest` let you install the page as an app and get reminders while it's running.

## Running your own copy

1. Create a Supabase project and run the SQL in `supabase/migrations/`.
2. In `index.html`, set `SUPA_URL` and `SUPA_KEY` to your project's URL and publishable key.
3. In Supabase, under Authentication, then URL Configuration, set the Site URL to the address where you host the page.
4. Host the folder on any static host, such as GitHub Pages.
