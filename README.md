# Nutrition ReAct

A personal nutrition and fitness tracker with an AI coach. You sign in, see today's calories and macros on a dashboard, and chat with a coach that knows your targets and what you have eaten so far.

**Stack:** Flutter (web first) · Python / FastAPI · SQLite · any OpenAI-compatible LLM API (Groq by default)

---

## What works today

- **Sign up and sign in** with email and password (JWT, valid for 24 hours).
- **Dashboard** with live data: calorie ring (shows "N over" when you pass your target), protein bar, carbs and fat, and your 5 most recent meals and workouts. It has loading, error and empty states.
- **AI chat**: each message is answered by an LLM that is told your name, goal, daily targets and today's totals. Exchanges are saved to the `chat_history` table.
- **Logging API**: add meals and workouts with `POST /api/meals` and `POST /api/workouts`, with input validation.
- **Light and dark theme** that follows your system or browser setting.

## Not built yet

- The **Logging tab** form is not connected. Add data through the API for now (see [Try it](#3-try-it)).
- The **Analytics tab** shows placeholder numbers.
- Chat answers each message on its own: no memory of earlier messages and no streaming.
- The **ReAct agent with tools** from the original design (nutrition lookup, calorie calculator, trend analysis, USDA and Spoonacular integrations, WebSocket streaming of reasoning steps) is planned, not implemented. See the [design spec](docs/superpowers/specs/2026-12-07-fitness-nutrition-react-design.md).
- The login token is kept in memory, so reloading the page signs you out.

---

## Quick start

You need Python 3.10+ and Flutter 3.x with web support (`flutter doctor`).

### 1. Backend

```bash
cd nutrition-react-backend
python3 -m venv .venv
source .venv/bin/activate        # Windows: .venv\Scripts\activate
pip install -r requirements.txt
```

Create `nutrition-react-backend/.env`:

```
SECRET_KEY=change-me
LLM_API_KEY=your_groq_key        # free key at https://console.groq.com
```

Start the server from the `nutrition-react-backend` folder (it reads `.env` from the current directory):

```bash
uvicorn main:app --reload --port 8000
```

The SQLite database (`nutrition_react.db`) is created on first start. Check it with `curl http://localhost:8000/health`. Interactive API docs are at http://localhost:8000/docs.

### 2. Frontend

In another terminal:

```bash
cd nutrition-react-flutter
flutter pub get
flutter run -d web-server --web-port 8080 --web-hostname localhost
```

Open http://localhost:8080. The app talks to `http://localhost:8000`; change it in `lib/config/api_config.dart`.

### 3. Try it

Sign up in the app. A new account has no data, so the dashboard shows zeros. Add a meal through the API, then press the refresh icon on the dashboard:

```bash
TOKEN=$(curl -s -X POST http://localhost:8000/api/auth/login \
  -H 'Content-Type: application/json' \
  -d '{"email":"you@example.com","password":"your-password"}' \
  | python3 -c 'import sys,json; print(json.load(sys.stdin)["access_token"])')

curl -X POST http://localhost:8000/api/meals \
  -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' \
  -d '{"food_name":"Oatmeal","calories":350,"protein_g":12,"carbs_g":60,"fat_g":7}'
```

Then open the Chat tab and ask something like "I want to lose weight, I eat 3 meals a day".

---

## Configuration

Set these in `nutrition-react-backend/.env`. Restart the backend after changing them: `--reload` only watches `.py` files, not `.env`.

| Variable | Default | Purpose |
|---|---|---|
| `SECRET_KEY` | `your-secret-key-change-in-production` | Signs login tokens. Set your own. |
| `LLM_API_KEY` | empty | Key for the chat model. Without it `/api/chat` returns 503. |
| `LLM_BASE_URL` | `https://api.groq.com/openai/v1` | Any OpenAI-compatible provider. |
| `LLM_MODEL` | `openai/gpt-oss-120b` | Model name at that provider. |
| `DATABASE_URL` | `sqlite:///./nutrition_react.db` | Database location. |
| `DEBUG` | `true` | |

`GEMINI_API_KEY`, `USDA_API_KEY` and `SPOONACULAR_API_KEY` are accepted by `config.py` but nothing uses them yet.

Provider model names change over time. To list what your key can use:

```bash
curl -s https://api.groq.com/openai/v1/models -H "Authorization: Bearer $LLM_API_KEY"
```

---

## API

All `/api/*` routes except register and login need `Authorization: Bearer <token>`. "Today" means the server's local date.

| Method | Path | Body / response |
|---|---|---|
| GET | `/health` | `{"status": "ok"}` |
| POST | `/api/auth/register` | `{email, username, password, name}` → the user |
| POST | `/api/auth/login` | `{email, password}` → `{access_token, token_type}` |
| GET | `/api/auth/me` | the signed-in user |
| POST | `/api/meals` | `{food_name, calories, protein_g, carbs_g, fat_g}` |
| POST | `/api/workouts` | `{type, duration_minutes, intensity}` |
| GET | `/api/dashboard` | `{name, targets, totals, recent}` for today |
| POST | `/api/chat` | `{content}` → `{type: "final_response", content, timestamp}` |

- **Limits:** meal `calories` 0 to 20000; `protein_g`, `carbs_g`, `fat_g` 0 to 2000; names must not be empty; workout `duration_minutes` 1 to 1440; chat `content` 1 to 2000 characters.
- **Errors:** invalid input returns 422 with a list of `{loc, msg, type}`. Chat returns 503 if `LLM_API_KEY` is not set and 502 if the model provider fails.
- **Dashboard:** `targets` are the user's daily calories and protein (defaults 2000 kcal and 150 g), `totals` are today's sums, and `recent` holds up to 5 meals and workouts, newest first.

---

## Tests

```bash
# backend: 41 tests, the LLM is mocked, no network needed
cd nutrition-react-backend && python -m pytest -q

# frontend
cd nutrition-react-flutter && flutter test && flutter analyze
```

`flutter analyze` reports some older info and warning lines that predate the current work; there are no errors.

---

## Project structure

```
nutrition-react-backend/
├── main.py                  FastAPI app, CORS, 422 handler, routers
├── config.py                Settings read from .env
├── database/                SQLAlchemy models (User, Meal, Workout, ChatHistory) and setup
├── routes/
│   ├── auth.py              register, login, me
│   ├── tracking.py          meals, workouts, dashboard
│   └── chat.py              POST /api/chat
├── agent/llm_client.py      one call to an OpenAI-compatible chat API
├── schemas/schemas.py       request and response models with limits
├── utils/auth.py            password hashing and JWT helpers
└── tests/                   auth, dashboard, chat and LLM client tests

nutrition-react-flutter/
├── lib/
│   ├── main.dart            app shell, login gate, tab navigation
│   ├── theme.dart           light and dark theme (Barlow via google_fonts)
│   ├── config/api_config.dart
│   ├── services/api_service.dart   login, dashboard and chat calls, 15 s timeouts
│   ├── screens/             login, dashboard, chat, logging, analytics
│   └── widgets/stat_card.dart
└── test/                    home screen, chat screen and API service tests

docs/superpowers/            design specs and implementation plans
```

---

## How chat works

`POST /api/chat` builds a short system prompt from the signed-in user (name, fitness goal, daily targets, today's totals from the same code as the dashboard), sends it with the user's message to the configured LLM, and returns the reply. The server waits at most 14 seconds so it can answer with a clean error before the app's 15 second request timeout. The API key stays on the server and is never sent to the app or written to logs.

---

## Troubleshooting

| Problem | Fix |
|---|---|
| Chat shows "The AI service is unavailable" | Read the backend terminal. `LLM returned HTTP 404` means the model name is wrong, 401 means a bad key, 429 means a rate limit. |
| Chat error "AI is not configured on the server" (503) | Set `LLM_API_KEY` in `.env` and restart the backend. |
| `flutter run` says "No pubspec.yaml file found" | Run it from `nutrition-react-flutter`, not the repo root. |
| Port 8000 or 8080 already in use | `lsof -i :8000`, then stop that process or use another port. |
| App stuck on the loading spinner, or new package missing | Stop `flutter run` and start it again. Hot reload does not pick up `pubspec.yaml` changes. |
| Signed out after reloading the page | Expected: the token is kept in memory only. |
| Theme switches between light and dark | The app follows the system or browser color scheme. |

---

## Roadmap

1. Connect the Logging tab to `POST /api/meals` and `POST /api/workouts`.
2. Real data for the Analytics tab.
3. Chat memory (the `chat_history` rows are already saved) and streaming replies.
4. The ReAct tool loop from the design spec.

---

## More documentation

- [Original design spec](docs/superpowers/specs/2026-12-07-fitness-nutrition-react-design.md)
- Dashboard: [design](docs/superpowers/specs/2026-12-08-dashboard-backend-design.md), [plan](docs/superpowers/plans/2026-12-08-dashboard-backend.md)
- Chat: [design](docs/superpowers/specs/2026-12-08-chat-backend-design.md), [plan](docs/superpowers/plans/2026-12-08-chat-backend.md). The chat design predates the switch from Gemini to an OpenAI-compatible provider (Groq).

`API_GUIDE.md`, `GETTING_STARTED.md`, `RUN_LOCALLY.md` and `nutrition-react-flutter/README_FLUTTER.md` were written earlier and do not cover the login screen, dashboard or chat. Treat this README as current.
