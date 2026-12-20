# ALTRA

**Stronger every week. Smarter every workout. No need to rush the process.**

A mobile-first personal fitness web app for a beginner building functional strength, stamina and confidence at home, preparing to learn Muay Thai, and training around endometriosis and fluctuating energy.

Prepare → Fuel → Hydrate → Warm up → Train → Cool down → Recover → Track progress.

| Dashboard | Readiness check | Recovery day | Workout |
|---|---|---|---|
| ![](docs/screenshots/dashboard.png) | ![](docs/screenshots/readiness.png) | ![](docs/screenshots/recovery-day.png) | ![](docs/screenshots/workout.png) |

## What it does

- **Onboarding and profile**: age, optional height and weight (never required), activity, experience, workout days, session length, equipment, 9 goals, diet (general or pescatarian, dairy separate), allergies, sensitivities, dislikes, budget, movements to avoid. All editable in Settings.
- **12-week program in 4 phases** (Foundation, Strength Development, Conditioning, Muay Thai Readiness). Moving on depends on readiness signs (time, sessions completed, effort, recovery), not the calendar. Repeat or step back anytime.
- **Endometriosis-aware daily check-in**: energy, pelvic pain, fatigue, flare-up, readiness → Green (normal), Yellow (gentle) or Red (recovery day). Never encourages exercising through significant pain, never uses cycle phase to predict readiness, never auto-assigns strenuous abdominal work on gentle days.
- **Flexible weekly schedule**: editable rhythm, move or let go of missed workouts (never doubled), rest-day guidance, gentle restart after a long break.
- **Guided workout flow**: check-in, pre-workout fuel, hydration, auto-started warm-up timer, main workout (sets, reps, rest timer, replace, skip, mark uncomfortable, end anytime), cool-down, refuel, completion log, progress update.
- **Exercise library** (~75 movements) with animated demonstrations, target muscles, steps, dose, rest, easier options, common mistakes, safety, alternatives and an equipment-free version. Equipment guide.
- **Muay Thai Basics**: stance, guard, footwork, weight shifting, jab, cross, shadowboxing, knee, hip mobility, balance and coordination, with practice routines. Not a substitute for a coach.
- **Prepare & Recover**: warm-ups (general, upper, lower, Muay Thai; normal, gentle, recovery-only) and cool-downs with countdown timers and done / skipped / uncomfortable marking, gentle recovery routines and a breathing pacer.
- **Fuel & Hydrate**: hydration tracker (water, electrolyte, other; before, during, after; no fixed target), food log, before-and-after workout meals, meal planner (quick, full, affordable, no-cook, easy, meal prep) using Philippine supermarket ingredients, nutrition education and an optional protein estimate.
- **Progress Tracker**: consistency, readiness, energy and effort charts, fitness tests (push-ups, resistance, guard hold, shadowboxing, walking, balance, mobility), weekly summaries, history, notes, milestones. Rest days count; no guilt streaks.
- **Settings**: reminders, privacy (discreet wording, keep health details on the device, delete health details), JSON backup and restore, CSV export, dark mode.

ALTRA is an educational fitness app, not a medical device, and does not replace advice from a doctor or a qualified coach.

## Data and sign-in

Everything is saved in the browser (local storage) and works offline after the first load. Optional email and password sign-in (Supabase, same account as 30 Before 30) syncs between devices using the same `docs` table as 30 Before 30, with collections named `altra/*`. With "Sync health details" off, readiness and symptom details never leave the device. See [docs/SUPABASE.md](docs/SUPABASE.md).

## Develop

```bash
flutter pub get
flutter analyze
flutter test --exclude-tags render
flutter run -d chrome
```

Stack: Flutter web, flutter_bloc (one `AppCubit` over a `LocalStore` document store), go_router, fl_chart, shared_preferences, supabase_flutter.

```
lib/
  content/   exercise library, poses and animated demos, program templates, nutrition, safety text
  logic/     readiness, planner (sessions, swaps, equipment fallbacks), schedule, progress
  data/      models, local store, cloud sync
  state/     AppCubit and AppData snapshot
  ui/        screens, workout players, widgets
```

## Deploy

`.github/workflows/pages.yml` tests, builds and publishes to GitHub Pages on every push to `main` (Settings → Pages → Source: GitHub Actions).
