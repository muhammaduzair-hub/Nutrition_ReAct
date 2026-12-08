from pydantic import BaseModel, Field, StringConstraints
from typing import Annotated, Optional
from datetime import datetime

# User Schemas
class UserCreate(BaseModel):
    email: str
    username: str
    password: str
    name: str

class UserResponse(BaseModel):
    id: int
    email: str
    username: str
    name: str
    fitness_goal: str
    calorie_target: int
    protein_target_g: float
    
    class Config:
        from_attributes = True

# Workout Schemas
class WorkoutCreate(BaseModel):
    type: str = Field(min_length=1)
    duration_minutes: int = Field(gt=0, le=1440)
    intensity: str = Field(min_length=1)

class WorkoutResponse(BaseModel):
    id: int
    type: str
    duration_minutes: int
    intensity: str
    
    class Config:
        from_attributes = True

# Meal Schemas
class MealCreate(BaseModel):
    food_name: str = Field(min_length=1)
    calories: int = Field(ge=0, le=20000)
    # bounds also reject inf/NaN, which would poison the day's SUM
    protein_g: float = Field(ge=0, le=2000)
    carbs_g: float = Field(ge=0, le=2000)
    fat_g: float = Field(ge=0, le=2000)

class MealResponse(BaseModel):
    id: int
    food_name: str
    calories: int
    protein_g: float
    carbs_g: float
    fat_g: float
    
    class Config:
        from_attributes = True

# Chat Schemas
class ChatMessage(BaseModel):
    content: Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=2000)]

class ChatResponse(BaseModel):
    type: str
    content: str
    timestamp: datetime

# Dashboard Schemas
class DashboardTargets(BaseModel):
    calories: int
    protein_g: float

class DashboardTotals(BaseModel):
    calories: int
    protein_g: float
    carbs_g: float
    fat_g: float

class ActivityItem(BaseModel):
    kind: str  # 'meal' or 'workout'
    title: str
    detail: str
    at: datetime

class DashboardResponse(BaseModel):
    name: str
    targets: DashboardTargets
    totals: DashboardTotals
    recent: list[ActivityItem]
