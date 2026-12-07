from pydantic import BaseModel
from typing import Optional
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
    type: str
    duration_minutes: int
    intensity: str

class WorkoutResponse(BaseModel):
    id: int
    type: str
    duration_minutes: int
    intensity: str
    
    class Config:
        from_attributes = True

# Meal Schemas
class MealCreate(BaseModel):
    food_name: str
    calories: int
    protein_g: float
    carbs_g: float
    fat_g: float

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
    content: str

class ChatResponse(BaseModel):
    type: str
    content: str
    timestamp: datetime
