# Dashboard ↔ Backend + visual refresh (short design)

Date: 2026-12-08 · Size: medium · Status: approved by user (login choice, design, visual direction, Barlow via `google_fonts`)

## Intent
Dashboard tab shows hardcoded numbers. Make it show the signed-in user's real data from the FastAPI backend, behind a real login, and give the app a coherent, accessible look (user asked: "enhance the design as well").

## Goals
- Real login / sign-up screen in front of the 4 tabs (user's choice).
- `GET /api/dashboard` returns user name, today's totals, targets, and recent activity.
- `POST /api/meals` and `POST /api/workouts` so data can exist (spec routes, spec names).
- Dashboard fetches on load, with loading and error states; 401 sends user back to login.
- One app theme (light + dark) used by every tab; login screen and dashboard fully redesigned.

## Non-goals
- Logging tab wiring. It stays as is, so a new user sees zeros until data is added (curl for now). Natural next task.
- Redesigning Chat, Logging, Analytics layouts: they only inherit the new theme.
- AI Recommendations card stays static text; it gets a "Preview" tag so it does not pass as live AI.
- Carb / fat targets (none in the data model): show consumed amount only.
- Workout calories burned (no column): show duration + intensity only.
- Times on recent activity: `created_at` is naive UTC, so local hours would be wrong. Order only, for now.
- Persisting the token across reloads (needs `shared_preferences`): memory only.
- Skeleton loaders, custom illustrations.

## Constraints
- Reuse `get_current_user`, existing `Meal` / `Workout` models and schemas; reuse `lib/widgets/stat_card.dart` for the Carbs and Fat tiles.
- One new Dart dependency, **`google_fonts`** (Barlow Condensed + Barlow). Pub resolution is untested; if it does not resolve against Flutter 3.38, fall back to the default Material font and say so. No other new dependencies.
- "Today" = server local date. `# ponytail:` comment, per-user timezone when needed.

## Approaches
- **A (chosen):** server-side `GET /api/dashboard` per spec; Flutter does one request and renders it. Totals live in one place. Theme in one new `lib/theme.dart`.
- B: Flutter calls list endpoints and sums client-side. More endpoints, more requests, totals logic in the client. Rejected.
- C: seeded demo user, skip login. Rejected by user.
- Visual: flat green style from the UI/UX skill (Flat Design, "healthy green + macro orange", Barlow fitness pairing). Rejected: Material default purple-blue (generic), glass / gradient styles (skill says avoid shadows, low-energy muted palettes).

## Design
**Backend**
- New `routes/tracking.py` (meals, workouts, dashboard in one router). Registered in `main.py`.
- `GET /api/dashboard` →
  `{name, targets:{calories, protein_g}, totals:{calories, protein_g, carbs_g, fat_g}, recent:[{kind:'meal'|'workout', title, detail, at}]}`; `recent` = today's 5 newest across meals and workouts.
- `DashboardResponse` schema (with `name`) in `schemas/schemas.py`.
- Test `tests/test_dashboard.py` (fixtures moved to `tests/conftest.py`).

**Flutter**
- `ApiService`: fix `login` (`email`), `register` (`name`, accept 200), `getDashboard`, add `loggedIn` notifier, `logout`, `ApiException`. Fix endpoint constants.
- `main.dart`: root shows `LoginScreen` until logged in, then `HomeScreen`; logout icon in app bar; both themes from `lib/theme.dart`.
- `DashboardScreen` stateful: fetch in `initState`, spinner, error + Retry, refresh icon button (not pull-to-refresh: `HomeScreen` wraps every tab in a `SingleChildScrollView`, so `RefreshIndicator` cannot fire).

## Visual design
Direction: flat, bright, athletic. No shadows or gradients; 1px borders; 16px card radius; 8px spacing grid; content centered, max width 720 on wide screens.

| Token | Light | Dark | Notes (contrast measured) |
|---|---|---|---|
| background | `#ECFDF5` | `#0F1A17` | |
| card | `#FFFFFF` | `#16251F` | 1px border `#D5EBE3` / `#24382F` |
| text | `#0F172A` | `#E6F4EF` | 16.9:1 / 14.1:1 |
| muted text | `#475569` | `#94A3B8` | 7.6:1 / 6.2:1 |
| primary | `#047857`, white text | `#34D399`, dark text | 5.5:1 / 9.3:1. Skill's `#059669` only reaches 3.8:1 with white, so darkened |
| protein / accent graphics | `#EA580C` (text uses `#C2410C`, 5.2:1) | `#FB923C` | orange used for bars and icons only; 3.6:1 is fine for graphics |
| error | `#DC2626` text `#B91C1C` | derive, check ≥ 4.5:1 | never color alone: icon + message |
| input border | ≥ 3:1 against its surface (e.g. `#64748B`) | same rule | |

Type: Barlow Condensed 700 for wordmark, screen titles, big numbers; Barlow for everything else. Body ≥ 16sp, numbers with tabular figures. Fonts via `google_fonts`.

Login screen: logo tile + wordmark + tagline; one card with segmented "Sign in | Create account"; visible field labels (no placeholder-only), password show/hide toggle with tooltip, autofill hints, Enter submits, inline field errors on blur/submit plus server error with icon; 48dp minimum targets; one filled primary button.

Dashboard: greeting (name from API) and date; calorie ring (animated 600ms, instant when the OS asks to reduce motion) with "kcal left", clamped to 0–100%; when over target the center says "X over" in the error color with an icon; protein bar (orange); Carbs and Fat tiles (`StatCard`); Recent activity rows with round tinted icons (meal orange, workout green); "Preview" coach-tip card; friendly empty state ("Nothing logged today" + "Log a meal or workout in the Logging tab."); semantic labels on the ring and bars for screen readers.

## Left to the builder
Widget layout details, error copy (sentence case, no "please", no exclamation marks), whether `recent` detail strings are formatted server- or client-side (default: server).
