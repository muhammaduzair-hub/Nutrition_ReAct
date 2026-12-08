import logging

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session

from agent.llm_client import LLMError, ask_llm
from config import settings
from database.db import get_db
from database.models import ChatHistory, User
from routes.auth import get_current_user
from routes.tracking import get_dashboard
from schemas.schemas import ChatMessage, ChatResponse, DashboardResponse

router = APIRouter(prefix="/api", tags=["chat"])
log = logging.getLogger(__name__)


def build_system_prompt(user: User, dash: DashboardResponse) -> str:
    targets, totals = dash.targets, dash.totals
    return (
        "You are a friendly, practical nutrition and fitness coach inside a tracking app.\n"
        f"The user is {user.name}. Their goal: {user.fitness_goal}.\n"
        f"Daily targets: {targets.calories} kcal, {targets.protein_g:g} g protein.\n"
        f"Eaten today so far: {totals.calories} kcal, {totals.protein_g:g} g protein, "
        f"{totals.carbs_g:g} g carbs, {totals.fat_g:g} g fat.\n"
        "Use these numbers when they matter to the question. "
        "Reply in plain text with no markdown, in under 150 words, with concrete next steps. "
        "Only help with nutrition and fitness; politely decline anything else. "
        "For medical conditions, suggest seeing a professional."
    )


@router.post("/chat", response_model=ChatResponse)
def chat(
    payload: ChatMessage,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    if not settings.llm_api_key:
        raise HTTPException(status_code=503, detail="AI is not configured on the server.")

    # reuse the dashboard route's own logic for today's totals and targets
    system = build_system_prompt(user, get_dashboard(user=user, db=db))
    try:
        reply = ask_llm(system, payload.content)
    except LLMError as exc:
        log.warning("LLM call failed: %s", exc)  # message is key-free by construction
        raise HTTPException(
            status_code=502, detail="The AI service is unavailable. Try again in a moment."
        ) from None

    row = ChatHistory(user_id=user.id, user_message=payload.content, agent_response=reply)
    db.add(row)
    db.commit()
    db.refresh(row)
    return ChatResponse(type="final_response", content=reply, timestamp=row.created_at)
