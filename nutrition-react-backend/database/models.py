from sqlalchemy import Column, Integer, String, Float, Date, DateTime, Text, ForeignKey
from sqlalchemy.ext.declarative import declarative_base
from datetime import datetime

Base = declarative_base()

class User(Base):
    __tablename__ = "users"
    
    id = Column(Integer, primary_key=True, index=True)
    email = Column(String, unique=True, index=True)
    username = Column(String, unique=True, index=True)
    password_hash = Column(String)
    name = Column(String)
    age = Column(Integer, nullable=True)
    fitness_goal = Column(String, default="maintenance")  # 'muscle_gain', 'fat_loss', 'maintenance'
    calorie_target = Column(Integer, default=2000)
    protein_target_g = Column(Float, default=150.0)
    created_at = Column(DateTime, default=datetime.utcnow)

class Workout(Base):
    __tablename__ = "workouts"
    
    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id"), index=True)
    type = Column(String)  # 'cardio', 'strength', 'yoga'
    duration_minutes = Column(Integer)
    intensity = Column(String)  # 'light', 'moderate', 'high'
    date = Column(Date)
    created_at = Column(DateTime, default=datetime.utcnow)

class Meal(Base):
    __tablename__ = "meals"
    
    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id"), index=True)
    food_name = Column(String)
    calories = Column(Integer)
    protein_g = Column(Float)
    carbs_g = Column(Float)
    fat_g = Column(Float)
    date = Column(Date)
    created_at = Column(DateTime, default=datetime.utcnow)

class ChatHistory(Base):
    __tablename__ = "chat_history"
    
    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id"), index=True)
    user_message = Column(Text)
    agent_response = Column(Text)
    reasoning_steps = Column(Text)  # JSON string
    created_at = Column(DateTime, default=datetime.utcnow)
