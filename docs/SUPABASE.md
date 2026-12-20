# Optional: sign-in and sync

STRONGER works fully without this: everything is saved in the browser on each device.
With it, you sign in with your email (no password) and your phone and computer share one copy.

STRONGER reuses the Supabase project and `docs` table already set up for 30 Before 30
(rows are stored with collection names starting `stronger.`, and row level security keeps
each person to their own rows), so there is no new table to create.

## One thing to add

In Supabase: **Authentication > URL Configuration > Redirect URLs**, add

```
https://sicoaadamco-afk.github.io/stronger/
```

Keep the 30 Before 30 address there too. Without this step, the sign-in email link
opens the wrong site.

## Health details

In Settings, **Sync health details** is on by default. Turn it off and readiness check-ins,
pain scores and symptom notes stay on the device only, even when signed in.

## Different Supabase project

Set repository variables `SUPABASE_URL` and `SUPABASE_KEY` (Settings > Secrets and variables >
Actions > Variables) and re-run the **Publish website** workflow. For the table, see the SQL in the
30 Before 30 repository's `docs/SUPABASE.md`.
