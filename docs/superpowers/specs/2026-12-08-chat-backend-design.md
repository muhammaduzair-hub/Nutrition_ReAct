# Chat tab ↔ real Gemini answer (short design)

Date: 2026-12-08 · Size: small · Status: approved by user (Gemini, `GEMINI_API_KEY` already in `.env`, lazy single-turn). Built; see "Changes after review" at the end.

## Intent
Chat tab replies with the same hardcoded "I'm analyzing your request..." text after 500 ms, whatever the user asks. Replace it with a real Gemini answer that knows the signed-in user's name, goal, targets and today's totals.

## Goals
- `POST /api/chat` behind `get_current_user`: body `{content}` → `{type: "final_response", content, timestamp}` (the shape the original spec uses for the final message; `ChatMessage` / `ChatResponse` schemas already exist).
- System prompt carries name, `fitness_goal`, daily targets and today's totals. Totals come from calling the existing `get_dashboard()` function, not a copy of its SQL.
- Successful exchange saved to `ChatHistory` (`user_message`, `agent_response`; `reasoning_steps` left empty).
- Clear errors the Chat tab can show as-is: key missing, model unreachable / timed out / bad reply, empty or oversized message.
- Chat tab: visible "thinking" bubble while waiting, readable error bubble with icon, text and a Retry button, no stuck spinner, never color-only.

## Non-goals
- ReAct tool loop, the spec's 6 tools, WebSocket streaming, reasoning-step bubbles. Follow-up task.
- Conversation memory: each message is answered on its own (user's choice). `ChatHistory` rows are written so memory is a ~10-line follow-up.
- Loading past chats when the tab opens; markdown rendering (the prompt asks for plain text); rate limiting.
- Touching `tracking.py` (uncommitted work from another session).

## Anti-goals
- The key must never reach Flutter, logs or any error body. Upstream error text is not forwarded to the client.
- Tests never touch the network.

## Constraints
- No new Python dependency: `httpx==0.25.2` is already pinned. `google-generativeai==0.3.0` stays in `requirements.txt` but is not used.
- One new setting in `config.py`: `gemini_model`. Default is confirmed with one live `models.list` call during the build (the original spec's `gemini-1.5-*` is likely retired; current docs use `gemini-3.5-flash` in examples); `.env` can override.
- Server-side Gemini timeouts: connect 3 s + write 2 s + read 9 s = 14 s worst case, so it answers with a clean error before Flutter's 15 s request timeout fires. (First cut used `timeout=12`, which httpx applies per phase; see below.)
- `main.py` gets 2 lines (import + `include_router`), `config.py` 1 line, `ChatMessage.content` gets length bounds. All other changes are new files or the two Flutter files named below.

## Approaches
- **A (chosen):** Gemini REST (`generateContent`, key in `x-goog-api-key` header) via `httpx` in one function `ask_gemini(system, message) -> str` in `agent/llm_client.py` (spec layout), plus `routes/chat.py`. Route tests monkeypatch `ask_gemini`; client tests use `httpx.MockTransport`. Stays independent of SDK age.
- B: `google-generativeai` 0.3.0 (already installed). 2023-era SDK tied to older model names and API surface, heavier to mock. Rejected.
- C: Flutter calls Gemini directly (`ApiConfig.geminiApiKey` exists). Ships the key to every browser. Rejected.
- Claude as provider: offered, user chose Gemini.

## Design
**Backend**
- `agent/llm_client.py`: `LLMError`, `ask_gemini(system, message)`. Raises `LLMError` on network error, timeout, non-200, or a reply with no text (e.g. safety block).
- `routes/chat.py`: `POST /api/chat`.
  - strip message; empty → 422; > 2000 chars → 422.
  - key empty → 503 `AI is not configured on the server.` (no network call, nothing saved).
  - `LLMError` → 502 `The AI service is unavailable. Try again in a moment.` (nothing saved).
  - success → save `ChatHistory`, return `ChatResponse`.
- Prompt: friendly nutrition and fitness coach; the user facts above; plain text, under about 150 words, practical; politely stays on nutrition / fitness; medical conditions → suggest a professional.
- Tests `tests/test_chat.py` (reuses `conftest.py` and `make_user`): auth required; reply and persistence; prompt contains name, targets, today's totals and the question; different questions give different replies; empty / blank / too long → 422; missing key → 503 with no LLM call; `LLMError` → 502 with nothing saved. `ask_gemini` itself: parses reply text, sends key header, HTTP error / empty candidates → `LLMError`.

**Flutter**
- `ApiService.sendChat(String message)` → reply text. Same pattern as `getDashboard`: bearer token, `_timeout`, `_error(response)` so server `detail` becomes `ApiException.message`.
- `chat_screen.dart`: replace the `Future.delayed` block. Thinking bubble (spinner + "Thinking…", announced to screen readers). Error bubble: icon + message + Retry (resends the same text). Input and send button disabled while waiting. 401 handled like `DashboardScreen` (logout). Layout unchanged; `HomeScreen` keeps the Chat tab out of the `SingleChildScrollView`.
- Tests (`test/chat_screen_test.dart`, `MockClient` via `http.runWithClient`): reply renders; thinking shown while pending; error shows message and Retry; Retry succeeds; timeout shows error, no stuck spinner.

## Left to the builder
Exact bubble styling (inherits `theme.dart`), error copy beyond the two server strings, system-prompt wording.

## Changes after review
A fresh reviewer read the finished work; these were fixed test-first:
- Timeout was per phase (up to 12 s each), so a slow connect plus slow reply could outlive Flutter's 15 s, leaving a saved reply the user never saw. Now 3 + 2 + 9 s.
- Chat input capped at 1000 characters (Dart counts characters, the server counts code points); a 422 now shows "Your message is empty or too long. Shorten it and try again." instead of "Request failed (422)".
- Reply and error bubbles are screen-reader live regions.
- Send button is disabled while waiting; the text field stays editable (typing and focus are not lost).
- Retry is a bordered button with an icon. A new question drops any earlier error bubble, so Retry never points at a stale failure.
- Prompt test now pins `2000 kcal, 150 g protein` and the totals line; added 401 sign-out test.

## Known gap (not fixed)
`HomeScreen` rebuilds the selected tab only (no `IndexedStack`), so leaving the Chat tab discards the conversation, and a request in flight is saved by the server but never shown. Fix is in `lib/main.dart` (uncommitted work from another session); left alone.

## Provider change: Gemini → Groq (OpenAI-style API)
Date: 2026-12-08, user decision. The configured Google key authenticates but every generation returns 403 "free tier is not available for this project", with no reliable fix (user wants a free key). User chose **Groq** (free, no credit card).
- `agent/llm_client.py::ask_gemini` becomes `ask_llm(system, message, *, transport=None) -> str`: `POST {llm_base_url}/chat/completions`, `Authorization: Bearer <key>`, body `{model, messages:[system, user]}`, reply at `choices[0].message.content`. Same `LLMError`, same timeouts (3 + 2 + 9 s), same error mapping (any failure → 502, key missing → 503).
- Settings in `config.py`: `llm_api_key` (empty), `llm_base_url` (`https://api.groq.com/openai/v1`), `llm_model` (confirmed with one live `/models` call once the key exists). The old `gemini_model` line is removed; the pre-existing `gemini_api_key` setting is left alone, unused. Any OpenAI-compatible provider (OpenRouter, Cerebras) works by changing these three values.
- Rationale: one generic call instead of a Groq-only client; no new dependency. The user creates the key and puts it in `.env` as `LLM_API_KEY`.
- Non-goals unchanged.
