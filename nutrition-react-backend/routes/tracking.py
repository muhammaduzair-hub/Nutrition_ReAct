from datetime import date

from fastapi import APIRouter, Depends
from sqlalchemy import func
from sqlalchemy.orm import Session

from database.db import get_db
from database.models import Meal, User, Workout
from routes.auth import get_current_user
from schemas.schemas import (
    ActivityItem,
    DashboardResponse,
    DashboardTargets,
    DashboardTotals,
    MealCreate,
    MealResponse,
    WorkoutCreate,
    WorkoutResponse,
)

router = APIRouter(prefix="/api", tags=["tracking"])


@router.post("/meals", response_model=MealResponse)
def log_meal(
    payload: MealCreate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    meal = Meal(user_id=user.id, date=date.today(), **payload.model_dump())
    db.add(meal)
    db.commit()
    db.refresh(meal)
    return meal


@router.post("/workouts", response_model=WorkoutResponse)
def log_workout(
    payload: WorkoutCreate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    workout = Workout(user_id=user.id, date=date.today(), **payload.model_dump())
    db.add(workout)
    db.commit()
    db.refresh(workout)
    return workout


@router.get("/dashboard", response_model=DashboardResponse)
def get_dashboard(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    # ponytail: server-local "today"; per-user timezone when needed
    today = date.today()
    calories, protein, carbs, fat = (
        db.query(
            func.coalesce(func.sum(Meal.calories), 0),
            func.coalesce(func.sum(Meal.protein_g), 0.0),
            func.coalesce(func.sum(Meal.carbs_g), 0.0),
            func.coalesce(func.sum(Meal.fat_g), 0.0),
        )
        .filter(Meal.user_id == user.id, Meal.date == today)
        .one()
    )

    meals = (
        db.query(Meal)
        .filter(Meal.user_id == user.id, Meal.date == today)
        .order_by(Meal.created_at.desc())
        .limit(5)
        .all()
    )
    workouts = (
        db.query(Workout)
        .filter(Workout.user_id == user.id, Workout.date == today)
        .order_by(Workout.created_at.desc())
        .limit(5)
        .all()
    )
    recent = sorted(
        [
            ActivityItem(kind="meal", title=m.food_name, detail=f"{m.calories} kcal", at=m.created_at)
            for m in meals
        ]
        + [
            ActivityItem(
                kind="workout",
                title=w.type.capitalize(),
                detail=f"{w.duration_minutes} mins • {w.intensity}",
                at=w.created_at,
            )
            for w in workouts
        ],
        key=lambda item: item.at,
        reverse=True,
    )[:5]

    return DashboardResponse(
        name=user.name,
        targets=DashboardTargets(calories=user.calorie_target, protein_g=user.protein_target_g),
        totals=DashboardTotals(
            calories=int(calories), protein_g=float(protein), carbs_g=float(carbs), fat_g=float(fat)
        ),
        recent=recent,
    )
