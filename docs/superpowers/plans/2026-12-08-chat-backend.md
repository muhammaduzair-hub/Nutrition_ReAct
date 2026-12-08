# Chat ↔ Gemini Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans (native, one session). Steps use checkbox (`- [ ]`) syntax. **No commits**: the checkout is shared with another session's uncommitted work.

**Goal:** Chat tab shows a real Gemini answer that knows the user's name, goal, targets and today's totals.

**Architecture:** `agent/llm_client.py::ask_gemini` does one `httpx` POST to Gemini `generateContent`. `routes/chat.py` builds the system prompt (calling the existing `get_dashboard()`), calls `ask_gemini`, saves `ChatHistory`, returns `ChatResponse`. Flutter `ApiService.sendChat` + `ChatScreen` show thinking / error+Retry states.

**Tech Stack:** FastAPI, SQLAlchemy, httpx 0.25.2 (already pinned), pytest; Flutter 3.38, `http` (already a dependency).

**Spec:** `docs/superpowers/specs/2026-12-08-chat-backend-design.md`

## Global Constraints

- No new Python or Dart dependency. `requirements.txt` untouched.
- Do not edit `routes/tracking.py`; call `get_dashboard(user=user, db=db)` as a plain function.
- Tests never use the network. Backend tests set `settings.gemini_api_key` themselves via `monkeypatch` (the real `.env` has a key; never read or print it).
- Server → Gemini timeout 12 s; Flutter request timeout stays `_timeout` (15 s).
- Client-facing error strings are exactly: 503 `AI is not configured on the server.`, 502 `The AI service is unavailable. Try again in a moment.`
- Message limits: stripped, 1 to 2000 chars.
- Flutter: `flutter analyze` stays at the 11 baseline issues. Chat tab layout and `HomeScreen`'s no-scroll-wrap for tab 1 stay as is. Error state is never color-only.
- Commands: backend `cd nutrition-react-backend && .venv/bin/python -m pytest -q` (19 pass today); Flutter `cd nutrition-react-flutter && flutter test`.

## Review Focus

1. Whitespace-only message → 422, nothing saved; exactly 2000 chars OK, 2001 → 422. (Task 2)
2. Gemini 200 with no candidates (safety block) or non-JSON body → `LLMError` → 502, nothing saved. (Tasks 1, 2)
3. Upstream failure text and the API key never appear in the client response. (Task 2)
4. Prompt for user B never contains user A's totals. (Task 2)
5. Chat tab: double send while pending is impossible; leaving the tab mid-request does not throw (`mounted` check); reply JSON without a string `content` shows the error bubble, not a crash. (Task 3)

---

### Task 1: Gemini client

**Files:**
- Create: `nutrition-react-backend/agent/__init__.py` (empty), `nutrition-react-backend/agent/llm_client.py`, `nutrition-react-backend/tests/test_llm_client.py`
- Modify: `nutrition-react-backend/config.py` (add `gemini_model: str`)

**Interfaces:**
- Produces: `class LLMError(Exception)`; `ask_gemini(system: str, message: str, *, transport: httpx.BaseTransport | None = None) -> str`. Reads `settings.gemini_api_key` and `settings.gemini_model` at call time.

- [ ] **Step 1: Write failing tests** in `tests/test_llm_client.py`, using `httpx.MockTransport` and `monkeypatch.setattr(settings, "gemini_api_key", "test-key")`:
  - `test_returns_reply_text`: handler returns `{"candidates":[{"content":{"parts":[{"text":"Eat more protein."}]}}]}`; `ask_gemini("sys","hi",transport=...) == "Eat more protein."`. Handler also asserts request path ends `:generateContent`, header `x-goog-api-key == "test-key"`, body `system_instruction.parts[0].text == "sys"` and `contents[0].parts[0].text == "hi"`.
  - `test_http_error_raises` (status 500, and a second case 429), `test_no_candidates_raises` (`{"candidates":[]}` and `{"promptFeedback":{"blockReason":"SAFETY"}}`), `test_non_json_raises` (body `"oops"`), `test_network_error_raises` (handler raises `httpx.ConnectError`). Each: `pytest.raises(LLMError)`.
- [ ] **Step 2: Run** `.venv/bin/python -m pytest tests/test_llm_client.py -q`. Expected: FAIL, `ModuleNotFoundError: agent`.
- [ ] **Step 3: Implement** `agent/llm_client.py` and the `gemini_model` setting. URL `https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent`; one `httpx.Client(transport=transport, timeout=12)`; wrap every `httpx.HTTPError`, `ValueError` (bad JSON) and `KeyError/IndexError/TypeError` (shape) into `LLMError` with a short message that never contains the key or response body. Placeholder default for `gemini_model` until Task 4 confirms it.
- [ ] **Step 4: Run** the same command. Expected: all pass.

### Task 2: `POST /api/chat`

**Files:**
- Create: `nutrition-react-backend/routes/chat.py`, `nutrition-react-backend/tests/test_chat.py`
- Modify: `nutrition-react-backend/main.py` (import + `app.include_router(chat.router)`), `nutrition-react-backend/schemas/schemas.py` (`ChatMessage.content` → stripped, 1 to 2000 chars via `Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=2000)]`)

**Interfaces:**
- Consumes: `ask_gemini`, `LLMError` (Task 1); `get_current_user`; `get_dashboard(user=..., db=...) -> DashboardResponse`; `ChatMessage`, `ChatResponse`; `ChatHistory`.
- Produces: `POST /api/chat` `{content}` → 200 `{type:"final_response", content, timestamp}`. `build_system_prompt(user: User, dash: DashboardResponse) -> str` in `routes/chat.py`. The route calls `ask_gemini` by module-level name so tests can `monkeypatch.setattr("routes.chat.ask_gemini", fake)`.

- [ ] **Step 1: Write failing tests** in `tests/test_chat.py` (import `make_user`, `MEAL` from `tests.test_dashboard`; helper fixture sets `settings.gemini_api_key = "test-key"`; fake `ask_gemini` records `(system, message)` and returns `f"echo: {message}"`):
  - `test_chat_requires_auth` → 401.
  - `test_chat_reply_and_persisted`: 200, body `type == "final_response"`, `content == "echo: I want to lose weight, I eat 3 meals a day"`, one `ChatHistory` row with that `user_message` / `agent_response` (via `db_session`).
  - `test_prompt_has_user_context`: after logging `MEAL` for `User 1`, captured system contains `User 1`, `2000`, `150`, `350`, `12`, and the goal `maintenance`; captured message equals the question.
  - `test_prompt_isolated_per_user`: user 1 logs a meal, user 2 chats → system lacks `350`.
  - `test_different_questions_different_answers`: two questions → two different `content` values.
  - `test_blank_and_oversized_message`: `"   "` → 422, 2001 × `"a"` → 422, 2000 × `"a"` → 200; no row for the 422 cases.
  - `test_missing_key_503`: key `""` → 503 with the exact detail; fake not called; no row.
  - `test_llm_error_502`: fake raises `LLMError("secret upstream text test-key")` → 502, exact detail, response text lacks `secret upstream` and `test-key`, no row.
- [ ] **Step 2: Run** `.venv/bin/python -m pytest tests/test_chat.py -q`. Expected: FAIL (404s / import error).
- [ ] **Step 3: Implement** the route, `build_system_prompt` (coach persona; name, goal, targets, today's totals; plain text, no markdown, under about 150 words; stay on nutrition / fitness; medical conditions → suggest a professional), the `main.py` lines, and the schema change. Order inside the route: auth → validation (schema) → key check → `get_dashboard` → `ask_gemini` → save → return.
- [ ] **Step 4: Run** full backend suite. Expected: 19 old + new all pass.

### Task 3: Flutter chat

**Files:**
- Modify: `nutrition-react-flutter/lib/services/api_service.dart` (add `sendChat`), `nutrition-react-flutter/lib/screens/chat_screen.dart`
- Create: `nutrition-react-flutter/test/chat_screen_test.dart`

**Interfaces:**
- Produces: `Future<String> ApiService.sendChat(String message)`: POST `ApiConfig.chatEndpoint` with `{'content': message}`, bearer token, `_timeout`, `_error(response)` on non-200; throws `ApiException(401, 'Not authenticated')` without a token; throws `ApiException(502, ...)` if the body has no string `content`.

- [ ] **Step 1: Write failing widget tests** in `test/chat_screen_test.dart` (`Scaffold(body: ChatScreen())` in `MaterialApp`; `http.runWithClient` + `MockClient`; sign in first through the mocked `/api/auth/login`):
  - reply bubble appears with the mocked `content`; `find.text('Thinking…')` visible while the mock future is pending and gone after.
  - mock returns 503 `{"detail":"AI is not configured on the server."}` → that text plus an error icon and a `Retry` button; tapping Retry with a now-successful mock shows the reply and removes the error bubble.
  - never-answering mock + `tester.pump(const Duration(seconds: 16))` → error bubble, no `CircularProgressIndicator`, send button enabled again.
  - while pending the send button is disabled (second tap sends no second request: count mock calls == 1).
  - reply JSON `{}` → error bubble, no exception.
  - whitespace-only input sends nothing.
- [ ] **Step 2: Run** `flutter test test/chat_screen_test.dart`. Expected: FAIL (no `sendChat`, simulated reply).
- [ ] **Step 3: Implement** `sendChat` (same pattern as `getDashboard`), then `ChatScreen`: replace the `Future.delayed` block with `await ApiService().sendChat(text)`; `_thinking` bool (spinner + "Thinking…" in a `Semantics(liveRegion: true)`), `mounted` check before every `setState`, error bubble = `Icons.error_outline` + message + `TextButton('Retry')` that resends the failed text, send button and field disabled while `_thinking`, 2000-char `LengthLimitingTextInputFormatter`, trim before send, 401 handled as in `DashboardScreen` (`addPostFrameCallback` → `ApiService().logout()`). Network or timeout errors show `Could not reach the server. Check your connection and retry.` Keep the existing layout.
- [ ] **Step 4: Run** `flutter test` and `flutter analyze`. Expected: all pass; analyze count equals the 11 baseline.

### Task 4: Live check

- [ ] **Step 1:** With the backend's own settings loaded (never printing the key), call Gemini `models.list` once, pick a current flash-class model that supports `generateContent`, set it as the `gemini_model` default in `config.py`. If the key is rejected or the network is down, keep the placeholder and report it.
- [ ] **Step 2:** Make sure the dev backend (port 8000, `--reload`) and Flutter server (8082) are up without restarting them; sign in in the browser pane, ask "I want to lose weight, I eat 3 meals a day" and a second, different question; check both answers differ and mention targets / totals. Also check an error bubble once: start a second backend on another port (for example 8001) with `GEMINI_API_KEY=` blank in its environment, and in the browser pane patch `XMLHttpRequest.prototype.open` to rewrite the `/api/chat` URL to that port (a closed port gives the network-error bubble). Do not stop or restart the dev servers on 8000 / 8082.
- [ ] **Step 3:** Re-run both full suites and `flutter analyze` and report the evidence.
