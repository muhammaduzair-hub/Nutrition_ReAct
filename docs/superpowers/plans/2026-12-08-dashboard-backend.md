# Dashboard ↔ Backend + Visual Refresh Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Dashboard tab shows the signed-in user's real data, behind a real login / sign-up screen, in a new flat green theme (light + dark) shared by every tab.

**Architecture:** One FastAPI router (`routes/tracking.py`) adds `POST /api/meals`, `POST /api/workouts`, `GET /api/dashboard` (server computes today's totals). Flutter gets one theme file (`lib/theme.dart`), an `ApiService` that holds the token plus a `ValueNotifier<bool> loggedIn`, and an app root that swaps `LoginScreen` / `HomeScreen` on it. `DashboardScreen` fetches once per mount.

**Tech Stack:** FastAPI, SQLAlchemy, pytest (backend, run with `.venv`); Flutter 3.38 web, `http`, new `google_fonts`.

**Spec:** `docs/superpowers/specs/2026-12-08-dashboard-backend-design.md` (read its "Visual design" table; this plan copies the values it needs)

## Global Constraints

- One new Dart dependency: `google_fonts` (Barlow Condensed + Barlow). If `flutter pub add google_fonts` does not resolve on Flutter 3.38, stop, keep the default Material font, and tell the user. No other new dependencies, Python or Dart.
- Reuse `get_current_user` (`routes/auth.py`), `Meal` / `Workout` models, `MealCreate` / `WorkoutCreate` / `MealResponse` / `WorkoutResponse` schemas, and `lib/widgets/stat_card.dart` (Carbs and Fat tiles).
- "Today" = `date.today()` on the server. Add `# ponytail: server-local "today"; per-user timezone when needed`.
- Token lives in memory only. AI Recommendations card stays static text, tagged "Preview".
- Carbs / fat: consumed amount only, no target. Workouts: duration + intensity only. No times on recent activity.
- Style: flat, no shadows or gradients, 1px card borders, 16px card radius, 8px spacing grid, content max width 720 centered. Body text ≥ 16sp. Interactive targets ≥ 48dp. Error text never relies on color alone (icon + message). Copy: sentence case, no "please", no exclamation marks.
- Chat, Logging, Analytics layouts are not redesigned; they only inherit the theme (Task 2 Step 6 keeps them readable).
- Do not touch `logMeal` / `logWorkout` bodies. No commits unless the user asks (Task 5 has the offer).
- Deviation from spec, deliberate: refresh is an icon button, not pull-to-refresh (`HomeScreen` wraps every tab in a `SingleChildScrollView`).

## Review Focus

Inputs the spec implies but a happy-path test would miss, most likely first. Each is pinned in the task named.

1. New user with no data: dashboard returns zeros and `recent: []`, not null or 500 (SQL `SUM` of no rows is NULL). → Task 1 `test_dashboard_empty_user`
2. Another user's rows must not appear. → Task 1 `test_dashboard_isolated_per_user`
3. Rows from a previous day must not count toward "today". → Task 1 `test_dashboard_excludes_other_days`
4. Calories over target: ring stays full (no value > 1 crash or overdraw), center reads "X over" with an icon in the error color. → Task 4 Step 4, checked in Task 5 Step 6
5. Wrong password, duplicate email, or unreachable server: login screen shows readable text and the button re-enables; never a stuck spinner. → Task 3 Step 3, checked in Task 5 Step 5

(The 5-newest cap is also pinned: Task 1 `test_dashboard_recent_capped_at_five_newest_first`.)

---

### Task 1: Backend endpoints

**Files:**
- Create: `nutrition-react-backend/tests/conftest.py`
- Modify: `nutrition-react-backend/tests/test_auth.py` (drop the lines moved to conftest)
- Create: `nutrition-react-backend/tests/test_dashboard.py`
- Modify: `nutrition-react-backend/schemas/schemas.py` (append)
- Create: `nutrition-react-backend/routes/tracking.py`
- Modify: `nutrition-react-backend/main.py:5,18` (import and include router)

**Interfaces:**
- Produces:
  - `POST /api/meals` body `MealCreate` → 200 `MealResponse`
  - `POST /api/workouts` body `WorkoutCreate` → 200 `WorkoutResponse`
  - `GET /api/dashboard` → 200 `DashboardResponse`:
    `{"name":str,"targets":{"calories":int,"protein_g":float},"totals":{"calories":int,"protein_g":float,"carbs_g":float,"fat_g":float},"recent":[{"kind":"meal"|"workout","title":str,"detail":str,"at":ISO datetime}]}`
  - All three: 401 without a valid bearer token.
  - `recent` item text: meal → title `food_name`, detail `"{calories} kcal"`; workout → title `type.capitalize()`, detail `"{duration_minutes} mins • {intensity}"`.

- [ ] **Step 1: Share test fixtures.** Move `engine`, `TestingSessionLocal`, `override_get_db`, and the `setup_db` and `client` fixtures from `tests/test_auth.py` verbatim into new `tests/conftest.py`; delete them (and imports they alone used) from `test_auth.py`. Add to conftest `db_session()` fixture: yields `TestingSessionLocal()`, closes after. `USER` and `auth_token` stay in `test_auth.py`.
- [ ] **Step 2: Confirm nothing broke.** Run `cd nutrition-react-backend && .venv/bin/python -m pytest tests/test_auth.py -v`. Expected: 3 passed.
- [ ] **Step 3: Write the failing tests** in `tests/test_dashboard.py`:

```python
from datetime import date, timedelta

from database.models import Meal

MEAL = {"food_name": "Oatmeal", "calories": 350, "protein_g": 12.0, "carbs_g": 60.0, "fat_g": 7.0}
WORKOUT = {"type": "cardio", "duration_minutes": 45, "intensity": "moderate"}


def make_user(client, n):
    """Register + log in user n; return its auth headers."""
    email = f"u{n}@example.com"
    client.post("/api/auth/register", json={"email": email, "username": f"u{n}", "password": "secret123", "name": f"User {n}"})
    token = client.post("/api/auth/login", json={"email": email, "password": "secret123"}).json()["access_token"]
    return {"Authorization": f"Bearer {token}"}


def test_tracking_requires_auth(client):
    assert client.get("/api/dashboard").status_code == 401
    assert client.post("/api/meals", json=MEAL).status_code == 401
    assert client.post("/api/workouts", json=WORKOUT).status_code == 401


def test_dashboard_empty_user(client):
    h = make_user(client, 1)
    data = client.get("/api/dashboard", headers=h).json()
    assert data["name"] == "User 1"
    assert data["targets"] == {"calories": 2000, "protein_g": 150.0}
    assert data["totals"] == {"calories": 0, "protein_g": 0.0, "carbs_g": 0.0, "fat_g": 0.0}
    assert data["recent"] == []


def test_dashboard_totals_and_recent(client):
    h = make_user(client, 1)
    r = client.post("/api/meals", json=MEAL, headers=h)
    assert r.status_code == 200 and r.json()["food_name"] == "Oatmeal"
    assert client.post("/api/workouts", json=WORKOUT, headers=h).status_code == 200
    data = client.get("/api/dashboard", headers=h).json()
    assert data["totals"] == {"calories": 350, "protein_g": 12.0, "carbs_g": 60.0, "fat_g": 7.0}
    assert [(i["kind"], i["title"], i["detail"]) for i in data["recent"]] == [
        ("workout", "Cardio", "45 mins • moderate"),
        ("meal", "Oatmeal", "350 kcal"),
    ]


def test_dashboard_isolated_per_user(client):
    a, b = make_user(client, 1), make_user(client, 2)
    client.post("/api/meals", json=MEAL, headers=a)
    data = client.get("/api/dashboard", headers=b).json()
    assert data["totals"]["calories"] == 0 and data["recent"] == []


def test_dashboard_excludes_other_days(client, db_session):
    h = make_user(client, 1)
    uid = client.get("/api/auth/me", headers=h).json()["id"]
    db_session.add(Meal(user_id=uid, food_name="Old", calories=999, protein_g=1, carbs_g=1, fat_g=1,
                        date=date.today() - timedelta(days=1)))
    db_session.commit()
    data = client.get("/api/dashboard", headers=h).json()
    assert data["totals"]["calories"] == 0 and data["recent"] == []


def test_dashboard_recent_capped_at_five_newest_first(client):
    h = make_user(client, 1)
    for n in range(6):
        client.post("/api/meals", json={**MEAL, "food_name": f"Meal {n}"}, headers=h)
    data = client.get("/api/dashboard", headers=h).json()
    assert data["totals"]["calories"] == 6 * 350
    assert [i["title"] for i in data["recent"]] == [f"Meal {n}" for n in (5, 4, 3, 2, 1)]
```

- [ ] **Step 4: Run to verify it fails.** `.venv/bin/python -m pytest tests/test_dashboard.py -v`. Expected: all 6 FAIL (404 on the new routes).
- [ ] **Step 5: Add schemas** to `schemas/schemas.py`: `DashboardTargets(calories: int, protein_g: float)`, `DashboardTotals(calories: int, protein_g: float, carbs_g: float, fat_g: float)`, `ActivityItem(kind: str, title: str, detail: str, at: datetime)`, `DashboardResponse(name: str, targets, totals, recent: list[ActivityItem])`.
- [ ] **Step 6: Implement `routes/tracking.py`** with `router = APIRouter(prefix="/api", tags=["tracking"])` and:
  - `log_meal(payload: MealCreate, user=Depends(get_current_user), db=Depends(get_db)) -> MealResponse` at `POST /meals`: insert `Meal(user_id=user.id, date=date.today(), **payload.model_dump())`.
  - `log_workout(payload: WorkoutCreate, ...) -> WorkoutResponse` at `POST /workouts`: same with `Workout`.
  - `get_dashboard(user=Depends(get_current_user), db=Depends(get_db)) -> DashboardResponse` at `GET /dashboard`: totals via `func.coalesce(func.sum(col), 0)` filtered by `user_id` and `date == today`; `name` and targets from `user.name`, `user.calorie_target`, `user.protein_target_g`; recent = today's meals and workouts, each ordered by `created_at` desc limit 5, merged, sorted by `created_at` desc, first 5.
- [ ] **Step 7: Register the router** in `main.py` (`from routes import auth, tracking`; `app.include_router(tracking.router)`).
- [ ] **Step 8: Run all backend tests.** `.venv/bin/python -m pytest -v`. Expected: 9 passed (3 auth + 6 dashboard).

---

### Task 2: Theme and font

**Files:**
- Modify: `nutrition-react-flutter/pubspec.yaml`, `pubspec.lock` (via `flutter pub add`)
- Create: `nutrition-react-flutter/lib/theme.dart`
- Modify: `nutrition-react-flutter/lib/main.dart` (`theme:` / `darkTheme:` in `NutritionReactApp`)

**Interfaces:**
- Produces: `class AppTheme { static final ThemeData light; static final ThemeData dark; }` in `lib/theme.dart` (Material 3, built from an explicit `ColorScheme`, not `fromSeed`). Later tasks read these `ColorScheme` slots, which must exist in both themes with the values below:

| slot | light | dark |
|---|---|---|
| `primary` / `onPrimary` | `#047857` / `#FFFFFF` | `#34D399` / `#052E22` |
| `primaryContainer` / `onPrimaryContainer` | `#D1FAE5` / `#047857` | `#0F3D30` / `#6EE7B7` |
| `tertiary` (protein bar, graphics only) | `#EA580C` | `#FB923C` |
| `tertiaryContainer` / `onTertiaryContainer` | `#FFEDD5` / `#C2410C` | `#3A2312` / `#FDBA74` |
| `error` / `onError` | `#B91C1C` / `#FFFFFF` | `#F87171` / `#2A0A0A` |
| `surface` (cards) / `onSurface` | `#FFFFFF` / `#0F172A` | `#16251F` / `#E6F4EF` |
| `onSurfaceVariant` (muted text) | `#475569` | `#94A3B8` |
| `outline` (input borders, ≥ 3:1) | `#64748B` | `#7C8B9A` |
| `outlineVariant` (card borders) | `#D5EBE3` | `#24382F` |
| `scaffoldBackgroundColor` | `#ECFDF5` | `#0F1A17` |

  - Text: `GoogleFonts.barlowTextTheme(base)` for everything, then `displaySmall`, `headlineLarge`, `headlineMedium`, `headlineSmall`, `titleLarge` replaced with `GoogleFonts.barlowCondensed(fontWeight: FontWeight.w700)`; headline styles add `fontFeatures: [FontFeature.tabularFigures()]`; `bodyLarge` / `bodyMedium` ≥ 16sp.
  - Component themes: `CardThemeData` (elevation 0, 16px radius, 1px `outlineVariant` border, margin zero), `InputDecorationTheme` (outlined, 12px radius, `outline` border, 2px `primary` focused, 2px `error` on error), `FilledButtonThemeData` (`minimumSize: Size.fromHeight(48)`, 12px radius), `AppBarTheme` (flat, `scaffoldBackgroundColor` fill, `scrolledUnderElevation: 0`, title = `titleLarge`), `BottomNavigationBarThemeData` (selected `primary`, unselected `onSurfaceVariant`, `surface` fill), `NavigationRailThemeData` (indicator `primaryContainer`).

- [ ] **Step 1: Add the dependency.** `cd nutrition-react-flutter && flutter pub add google_fonts`. Expected: resolves and prints `Got dependencies!`. If it fails, apply the fallback in Global Constraints and skip the font parts of Step 3.
- [ ] **Step 2: Check the palette's contrast** before coding it. Run a short script (e.g. `python3`, WCAG relative-luminance formula) over these pairs in both themes: `onSurface/surface`, `onSurface/scaffold`, `onSurfaceVariant/surface`, `onSurfaceVariant/scaffold`, `onPrimary/primary`, `onPrimaryContainer/primaryContainer`, `onTertiaryContainer/tertiaryContainer`, `error/surface`, `onError/error`. Expected: every ratio ≥ 4.5. Also `outline/surface` ≥ 3 and `tertiary/surface` ≥ 3. Adjust the failing hex by the smallest step and record the change in the spec table.
- [ ] **Step 3: Implement `lib/theme.dart`** to the Interfaces above.
- [ ] **Step 4: Use it in `main.dart`:** replace the two inline `ThemeData(...)` with `AppTheme.light` / `AppTheme.dark`. Keep `themeMode` default (system).
- [ ] **Step 5: Verify static checks.** `flutter analyze`. Expected: no `error •` lines, no new warnings beyond the baseline (two removed-lint, two unused-import).
- [ ] **Step 6: Keep the other tabs readable.** Run `grep -n "Colors\." lib/screens/chat_screen.dart lib/screens/logging_screen.dart lib/screens/analytics_screen.dart`. Replace only hardcoded colors that would become unreadable on the new light or dark surfaces (e.g. `Colors.white` text on a light card) with the matching `Theme.of(context).colorScheme` slot. No layout changes.

---

### Task 3: Auth plumbing and login screen

**Files:**
- Modify: `nutrition-react-flutter/lib/config/api_config.dart` (`logMealEndpoint` → `'/api/meals'`, `logWorkoutEndpoint` → `'/api/workouts'`)
- Modify: `nutrition-react-flutter/lib/services/api_service.dart`
- Create: `nutrition-react-flutter/lib/screens/login_screen.dart`
- Modify: `nutrition-react-flutter/lib/main.dart` (root gate, logout icon)

**Interfaces:**
- Consumes: Task 1 endpoints; existing `POST /api/auth/login` (`{email, password}` → `{access_token}`), `POST /api/auth/register` (`{email, username, password, name}` → 200); `AppTheme` (Task 2).
- Produces (in `api_service.dart`):
  - `class ApiException implements Exception { final int statusCode; final String message; ApiException(this.statusCode, this.message); }` — `message` is the response's `detail` when it is a String, else `'Request failed ($statusCode)'`; `toString()` returns `message`.
  - `ApiService().loggedIn` → `ValueNotifier<bool>`, false at start.
  - `Future<void> login(String email, String password)` — on 200 stores token, sets `loggedIn.value = true`; else throws `ApiException`.
  - `Future<void> register({required String username, required String email, required String password, required String name})` — accepts 200 or 201; throws `ApiException` otherwise.
  - `void logout()` — clears token, sets `loggedIn.value = false`.
  - `Future<Map<String, dynamic>> getDashboard()` — throws `ApiException(401, 'Not authenticated')` when no token; `ApiException` for any non-200.
  - `setToken` is removed (grep confirmed no callers). `logMeal` / `logWorkout` stay untouched.

- [ ] **Step 1: Edit `api_config.dart` constants** as listed.
- [ ] **Step 2: Rework `ApiService`** to the Interfaces above. One private helper turns a non-success `http.Response` into `ApiException` (parse JSON `detail`; tolerate non-JSON bodies).
- [ ] **Step 3: Create `LoginScreen`** (`StatefulWidget`, no constructor params), scrollable, centered, `ConstrainedBox(maxWidth: 400)`:
  - Header: 56dp rounded tile (`primaryContainer`, `Icons.eco` in `onPrimaryContainer`), wordmark "Nutrition ReAct" in `headlineMedium`, tagline "Eat smart. Train smarter." in `onSurfaceVariant`.
  - One `Card` holding a `SegmentedButton<bool>` ("Sign in" / "Create account") and a `Form` with `AutofillGroup`: email, password, plus username and name when creating an account. Fields use `labelText` (always-visible label), `autofillHints`, `textInputAction`, Enter submits; password has a show/hide `IconButton` with tooltip. Validation (`AutovalidateMode.onUserInteraction`): required for all shown fields, email must contain `@`; messages like "Enter your email".
  - Submit: `FilledButton` ("Sign in" / "Create account"), shows an inline spinner and ignores taps while `_busy`. If creating an account call `register(...)` then `login(email, password)`. Catch `ApiException` → server-error row (`Icons.error_outline` + `e.message`, `error` color, wrapped in `Semantics(liveRegion: true)`); any other error → `'Cannot reach server. Check your connection and try again.'`. Check `mounted` before `setState`; always clear `_busy`. Success needs no navigation (the root reacts to `loggedIn`).
- [ ] **Step 4: Gate the root in `main.dart`.** `NutritionReactApp.home` becomes `ValueListenableBuilder<bool>` on `ApiService().loggedIn`: `true` → `const HomeScreen()`, `false` → `const LoginScreen()`. Add `IconButton(Icons.logout, tooltip: 'Log out')` to `HomeScreen`'s `AppBar.actions` calling `ApiService().logout()`. Leave the two existing unused imports alone.
- [ ] **Step 5: Verify static checks.** `flutter analyze`. Expected: no `error •` lines, no new warnings beyond the baseline.

---

### Task 4: Live dashboard screen

**Files:**
- Modify: `nutrition-react-flutter/lib/screens/dashboard_screen.dart`

**Interfaces:**
- Consumes: `ApiService().getDashboard()`, `ApiException.statusCode`, `ApiService().logout()` (Task 3); response shape from Task 1; `ColorScheme` slots and text styles from Task 2; `StatCard({label, value, icon, color})`; `intl`'s `DateFormat` (already a dependency).

- [ ] **Step 1: Make `DashboardScreen` a `StatefulWidget`** (keep the `const DashboardScreen({Key? key})` constructor; `HomeScreen`'s `const` list depends on it). State holds `late Future<Map<String, dynamic>> _future`, set in `initState` and again by `_reload()` via `setState`. Switching tabs disposes and rebuilds the screen, so it refetches on each visit. Wrap the content in `Center` + `ConstrainedBox(maxWidth: 720)` with the existing padding rules.
- [ ] **Step 2: Header row**: left, small date line (`DateFormat('EEE, d MMM')`, `onSurfaceVariant`) over a greeting `"Good morning|afternoon|evening, {first word of name}"` in `headlineMedium` (by local hour); right, `IconButton(Icons.refresh, tooltip: 'Refresh')` calling `_reload`.
- [ ] **Step 3: `FutureBuilder` states.**
  - Waiting → centered `CircularProgressIndicator`.
  - Error: `ApiException` with `statusCode == 401` → in a post-frame callback call `ApiService().logout()` and render nothing; any other error → card with `Icons.cloud_off`, the message, and a `FilledButton` "Retry" calling `_reload`.
  - Data → the cards below.
- [ ] **Step 4: Render data.**
  - Summary card: private `_CalorieRing` (96dp `CircularProgressIndicator`, `strokeWidth: 10`, round cap, `value = (consumed / target).clamp(0, 1)`, track `primaryContainer`, bar `primary`; animated with `TweenAnimationBuilder` over 600ms `easeOutCubic`, `Duration.zero` when `MediaQuery.disableAnimationsOf(context)`). Center: remaining calories in `headlineSmall` plus "kcal left"; when consumed > target show `"{n} over"` in `error` with `Icons.warning_amber_rounded`. Wrap in `Semantics(label: 'Calories {c} of {t}, {n} left' or '..., {n} over')`. Beside it: "Calories" label, `"{c} / {t}"`, then "Protein · {p}g / {t}g" over a `LinearProgressIndicator` (`tertiary` on `tertiaryContainer`, 8dp, rounded, value clamped 0–1, same Semantics treatment). Numbers via `(v as num).toStringAsFixed(0)`.
  - Two `StatCard`s in a `Row` of `Expanded`s: Carbs (`Icons.grain`) and Fat (`Icons.water_drop`), value `"{n}g"`, `color: primary`.
  - Recent Activity card (title `titleLarge`): one row per `recent` item, `CircleAvatar` with `tertiaryContainer` + `Icons.restaurant` in `onTertiaryContainer` for `meal`, `primaryContainer` + `Icons.fitness_center` in `onPrimaryContainer` for `workout`; title / subtitle from `title` / `detail`. Empty → `Icons.event_available`, "Nothing logged today", "Log a meal or workout in the Logging tab."
  - Coach tip card: `primaryContainer` fill, `Icons.auto_awesome`, a small "Preview" label chip, the existing static sentence. No `withOpacity`.
- [ ] **Step 5: Verify static checks.** `flutter analyze`. Expected: no `error •` lines, no new warnings beyond the baseline.

---

### Task 5: End-to-end verification

**Files:** none (the demo user is created in the local dev database, `nutrition_react.db`).

- [ ] **Step 1: Confirm the running backend picked up Task 1.** `curl -s localhost:8000/openapi.json | python3 -c "import sys,json; print([p for p in json.load(sys.stdin)['paths'] if p.startswith('/api/d') or p in ('/api/meals','/api/workouts')])"`. Expected: lists `/api/dashboard`, `/api/meals`, `/api/workouts` (uvicorn `--reload` is running).
- [ ] **Step 2: Seed a demo user with curl.** Register `dashboard-demo@example.com` (name "Alex Demo"), log in, `POST /api/meals` (Oatmeal, 350 kcal, 12 protein) and `POST /api/workouts` (cardio, 45, moderate) with the bearer token, then `GET /api/dashboard`. Expected: totals 350 / 12 / 60 / 7 style numbers, `name` "Alex Demo", 2 `recent` items.
- [ ] **Step 3: Check CORS preflight for the Authorization header.** `curl -si -X OPTIONS localhost:8000/api/dashboard -H "Origin: http://localhost:8081" -H "Access-Control-Request-Method: GET" -H "Access-Control-Request-Headers: authorization"`. Expected: 200 and `access-control-allow-headers` includes `authorization`.
- [ ] **Step 4: Build and serve an isolated copy** (independent of the user's `flutter run` on 8080): `cd nutrition-react-flutter && flutter build web`, then run `python3 -m http.server 8081 -d build/web` in the background.
- [ ] **Step 5: Drive http://localhost:8081 in the browser pane (light mode).** Check, in order:
  1. Login screen shows first, in the new style.
  2. Wrong password → error row "Incorrect email or password"; button usable again.
  3. "Create account" with the demo email → "Email already registered".
  4. Empty email on submit → inline "Enter your email".
  5. Correct login → greeting "Good morning, Alex" (by hour), ring at 350 / 2000, protein bar, Carbs / Fat tiles, both activity rows, Preview tip; refresh icon re-fetches.
  6. Fresh user via "Create account" → "Nothing logged today" and zeros.
  7. Log out icon → back to login.
- [ ] **Step 6: Over-target case.** `POST /api/meals` for the demo user with 2500 kcal, reload the dashboard. Expected: ring full, center "N over" with the warning icon in the error color.
- [ ] **Step 7: Theme and layout checks.** Switch the pane to dark (`resize_window colorScheme: dark`): login, dashboard, and a click through Chat, Logging, Analytics are all readable. Resize to mobile (375 wide): bottom nav shows, no overflow stripes. Desktop width: `NavigationRail` shows, content centered at ≤ 720. Reset the viewport to desktop afterwards. `read_network_requests urlPattern: fonts.gstatic` shows Barlow font files loaded.
- [ ] **Step 8: Stop the 8081 server** (task-stop on its background task), then tell the user to press `R` in their `flutter run` terminal to see it on 8080.
- [ ] **Step 9: Offer to commit.** Ask the user. If yes, stage exactly: both docs under `docs/superpowers/`, `nutrition-react-backend/{main.py,routes/tracking.py,schemas/schemas.py,tests/conftest.py,tests/test_auth.py,tests/test_dashboard.py}`, `nutrition-react-flutter/{pubspec.yaml,pubspec.lock}` and `nutrition-react-flutter/lib/{main.dart,theme.dart,config/api_config.dart,services/api_service.dart,screens/login_screen.dart,screens/dashboard_screen.dart}` plus any file touched in Task 2 Step 6. Tell the user first that `pubspec.yaml` also carries their earlier uncommitted edits (`intl ^0.17`, removed assets/fonts block) and `requirements.txt` / `web/index.html` stay unstaged.
