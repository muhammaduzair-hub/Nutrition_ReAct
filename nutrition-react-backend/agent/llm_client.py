import httpx

from config import settings

# httpx limits each phase on its own. connect + write + read = 14 s worst case, under Flutter's
# 15 s request timeout, so the client gets a clean 502 and the server never saves an unseen reply.
TIMEOUT = httpx.Timeout(connect=3, write=2, read=9, pool=1)


class LLMError(Exception):
    """Model call failed. Message is short and safe to log: never the key or the upstream body."""


def ask_llm(system: str, message: str, *, transport: httpx.BaseTransport | None = None) -> str:
    """One chat turn against any OpenAI-compatible provider (Groq, OpenRouter, Cerebras...)."""
    body = {
        "model": settings.llm_model,
        "messages": [
            {"role": "system", "content": system},
            {"role": "user", "content": message},
        ],
    }
    try:
        with httpx.Client(transport=transport, timeout=TIMEOUT) as client:
            response = client.post(
                f"{settings.llm_base_url.rstrip('/')}/chat/completions",
                headers={"Authorization": f"Bearer {settings.llm_api_key}"},
                json=body,
            )
        if response.status_code != 200:
            raise LLMError(f"LLM returned HTTP {response.status_code}")
        text = (response.json()["choices"][0]["message"]["content"] or "").strip()
    except httpx.HTTPError as exc:
        raise LLMError(f"LLM request failed: {type(exc).__name__}") from None
    except (ValueError, KeyError, IndexError, TypeError, AttributeError):
        # bad JSON, or a reply with no choices / no content (e.g. blocked by a content filter)
        raise LLMError("LLM reply had no text") from None
    if not text:
        raise LLMError("LLM reply had no text")
    return text
