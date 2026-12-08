import pytest

from agent.llm_client import LLMError
from config import settings
from database.models import ChatHistory
from tests.test_dashboard import MEAL, make_user

QUESTION = "I want to lose weight, I eat 3 meals a day"
NOT_CONFIGURED = "AI is not configured on the server."
UNAVAILABLE = "The AI service is unavailable. Try again in a moment."


@pytest.fixture
def llm(monkeypatch):
    """Fake model: records (system, message) and echoes the question. Never touches the network."""
    monkeypatch.setattr(settings, "llm_api_key", "test-key")  # never depend on the real .env
    calls = []

    def fake(system, message):
        calls.append((system, message))
        return f"echo: {message}"

    monkeypatch.setattr("routes.chat.ask_llm", fake)
    return calls


def chat(client, headers, content):
    return client.post("/api/chat", json={"content": content}, headers=headers)


def rows(db_session):
    return db_session.query(ChatHistory).all()


def test_chat_requires_auth(client, llm):
    assert client.post("/api/chat", json={"content": "hi"}).status_code == 401
    assert llm == []


def test_chat_reply_and_persisted(client, db_session, llm):
    h = make_user(client, 1)
    r = chat(client, h, QUESTION)
    assert r.status_code == 200
    body = r.json()
    assert body["type"] == "final_response"
    assert body["content"] == f"echo: {QUESTION}"
    assert body["timestamp"]
    [row] = rows(db_session)
    assert (row.user_message, row.agent_response) == (QUESTION, f"echo: {QUESTION}")


def test_prompt_has_user_context(client, llm):
    h = make_user(client, 1)
    client.post("/api/meals", json=MEAL, headers=h)
    chat(client, h, QUESTION)
    [(system, message)] = llm
    assert message == QUESTION
    for expected in [
        "User 1",
        "maintenance",
        "2000 kcal, 150 g protein",  # targets
        "350 kcal, 12 g protein, 60 g carbs, 7 g fat",  # today's totals
    ]:
        assert expected in system


def test_prompt_isolated_per_user(client, llm):
    a, b = make_user(client, 1), make_user(client, 2)
    client.post("/api/meals", json=MEAL, headers=a)
    chat(client, b, QUESTION)
    [(system, _)] = llm
    assert "User 2" in system and "350" not in system and "User 1" not in system


def test_different_questions_different_answers(client, llm):
    h = make_user(client, 1)
    first = chat(client, h, QUESTION).json()["content"]
    second = chat(client, h, "How much protein is in an egg?").json()["content"]
    assert first != second


@pytest.mark.parametrize("content", ["", "   ", "a" * 2001])
def test_blank_and_oversized_message_rejected(client, db_session, llm, content):
    h = make_user(client, 1)
    assert chat(client, h, content).status_code == 422
    assert llm == [] and rows(db_session) == []


def test_message_at_limit_accepted_and_stripped(client, llm):
    h = make_user(client, 1)
    assert chat(client, h, "a" * 2000).status_code == 200
    assert chat(client, h, "  padded  ").status_code == 200
    assert llm[-1][1] == "padded"


def test_missing_key_503(client, db_session, llm, monkeypatch):
    monkeypatch.setattr(settings, "llm_api_key", "")
    h = make_user(client, 1)
    r = chat(client, h, QUESTION)
    assert r.status_code == 503 and r.json() == {"detail": NOT_CONFIGURED}
    assert llm == [] and rows(db_session) == []


def test_llm_error_502_hides_upstream_text_and_saves_nothing(client, db_session, llm, monkeypatch):
    def boom(system, message):
        raise LLMError("secret upstream text test-key")

    monkeypatch.setattr("routes.chat.ask_llm", boom)
    h = make_user(client, 1)
    r = chat(client, h, QUESTION)
    assert r.status_code == 502 and r.json() == {"detail": UNAVAILABLE}
    assert "secret upstream" not in r.text and "test-key" not in r.text
    assert rows(db_session) == []
