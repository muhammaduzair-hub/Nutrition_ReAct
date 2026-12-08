import json

import httpx
import pytest

from agent.llm_client import LLMError, ask_llm
from config import settings

OK_BODY = {"choices": [{"message": {"role": "assistant", "content": "Eat more protein."}}]}


@pytest.fixture(autouse=True)
def key(monkeypatch):
    # never depend on the real .env
    monkeypatch.setattr(settings, "llm_api_key", "test-key")
    monkeypatch.setattr(settings, "llm_base_url", "https://llm.test/v1")
    monkeypatch.setattr(settings, "llm_model", "test-model")


def transport(handler):
    return httpx.MockTransport(handler)


def test_returns_reply_text_and_sends_expected_request():
    seen = {}

    def handler(request: httpx.Request) -> httpx.Response:
        seen["url"] = str(request.url)
        seen["auth"] = request.headers.get("authorization")
        seen["body"] = json.loads(request.content)
        return httpx.Response(200, json=OK_BODY)

    assert ask_llm("sys", "hi", transport=transport(handler)) == "Eat more protein."
    assert seen["url"] == "https://llm.test/v1/chat/completions"
    assert seen["auth"] == "Bearer test-key"
    assert seen["body"]["model"] == "test-model"
    assert seen["body"]["messages"] == [
        {"role": "system", "content": "sys"},
        {"role": "user", "content": "hi"},
    ]
    # key travels in the header only, never in the URL
    assert "test-key" not in seen["url"]


def test_worst_case_wait_stays_under_flutter_timeout():
    # httpx limits each phase separately; connect + write + read must stay under Flutter's 15 s
    seen = {}

    def handler(request: httpx.Request) -> httpx.Response:
        seen.update(request.extensions["timeout"])
        return httpx.Response(200, json=OK_BODY)

    ask_llm("sys", "hi", transport=transport(handler))
    assert seen["connect"] + seen["write"] + seen["read"] <= 14


@pytest.mark.parametrize("status", [429, 500])
def test_http_error_raises(status):
    t = transport(lambda r: httpx.Response(status, json={"error": {"message": "secret upstream text"}}))
    with pytest.raises(LLMError) as exc:
        ask_llm("sys", "hi", transport=t)
    assert "secret upstream text" not in str(exc.value)
    assert "test-key" not in str(exc.value)


@pytest.mark.parametrize(
    "body",
    [
        {"choices": []},
        {"choices": [{"message": {"content": None}}]},
        {"choices": [{"message": {"content": "   "}}]},
        {"choices": [{"finish_reason": "content_filter"}]},
        {"error": {"message": "no choices"}},
    ],
)
def test_reply_without_text_raises(body):
    with pytest.raises(LLMError):
        ask_llm("sys", "hi", transport=transport(lambda r: httpx.Response(200, json=body)))


def test_non_json_body_raises():
    with pytest.raises(LLMError):
        ask_llm("sys", "hi", transport=transport(lambda r: httpx.Response(200, text="oops")))


def test_network_error_raises():
    def handler(request):
        raise httpx.ConnectError("boom")

    with pytest.raises(LLMError):
        ask_llm("sys", "hi", transport=transport(handler))
