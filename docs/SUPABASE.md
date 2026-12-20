# Optional: sign-in and sync

ALTRA works fully without this: everything is saved in the browser on each device.
With it, you sign in with your email and a password, and your phone, tablet and computer share one copy.
The same account works for 30 Before 30. (Magic links are not used: they break when opened inside a mail app's built-in browser.)

ALTRA reuses the Supabase project and `docs` table already set up for 30 Before 30
(rows are stored with collection names starting `altra/`; 30 Before 30 uses `t30/`; and row level security keeps
each person to their own rows), so there is no new table to create.

## One thing to add

In Supabase: **Authentication > URL Configuration > Redirect URLs**, list both apps (these are used by the email-confirmation link when creating an account):

```
https://sicoaadamco-afk.github.io/30-before-30/
https://sicoaadamco-afk.github.io/ALTRA/
```

Leave **Site URL** as the 30 Before 30 address, or either one; both are listed above.

## Health details

In Settings, **Sync health details** is on by default. Turn it off and readiness check-ins,
pain scores and symptom notes stay on the device only, even when signed in.

## Different Supabase project

Set repository variables `SUPABASE_URL` and `SUPABASE_KEY` (Settings > Secrets and variables >
Actions > Variables) and re-run the **Publish website** workflow. For the table, see the SQL in the
30 Before 30 repository's `docs/SUPABASE.md`.
