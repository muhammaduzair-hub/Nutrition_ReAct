# Nutrition ReAct API Guide

Complete API reference for backend integration.

## Base URL

```
http://localhost:8000
```

## Authentication

All endpoints (except login/register) require JWT authentication.

**Header Format:**
```
Authorization: Bearer <access_token>
```

**Token Type:** Bearer JWT

---

## Endpoints

### Authentication

#### Register User
```http
POST /api/auth/register
Content-Type: application/json

{
  "username": "john_doe",
  "email": "john@example.com",
  "password": "secure_password"
}
```

**Response (201 Created):**
```json
{
  "id": 1,
  "username": "john_doe",
  "email": "john@example.com",
  "created_at": "2026-12-08T12:00:00Z"
}
```

#### Login
```http
POST /api/auth/login
Content-Type: application/json

{
  "username": "john_doe",
  "password": "secure_password"
}
```

**Response (200 OK):**
```json
{
  "access_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "token_type": "bearer",
  "user_id": 1
}
```

---

### Meals

#### Log Meal
```http
POST /api/meals/log
Authorization: Bearer <token>
Content-Type: application/json

{
  "food_name": "Chicken Breast",
  "quantity_grams": 150,
  "logged_at": "2026-12-08T12:30:00Z"
}
```

**Response (200 OK):**
```json
{
  "id": 1,
  "user_id": 1,
  "food_name": "Chicken Breast",
  "quantity_grams": 150,
  "calories": 165,
  "protein": 31.0,
  "carbs": 0,
  "fat": 3.6,
  "logged_at": "2026-12-08T12:30:00Z"
}
```

#### Get Today's Meals
```http
GET /api/meals/today
Authorization: Bearer <token>
```

**Response (200 OK):**
```json
{
  "meals": [
    {
      "id": 1,
      "food_name": "Chicken Breast",
      "calories": 165,
      "protein": 31.0,
      "carbs": 0,
      "fat": 3.6,
      "logged_at": "2026-12-08T12:30:00Z"
    }
  ],
  "totals": {
    "calories": 1850,
    "protein": 120,
    "carbs": 240,
    "fat": 65
  }
}
```

---

### Workouts

#### Log Workout
```http
POST /api/workouts/log
Authorization: Bearer <token>
Content-Type: application/json

{
  "exercise_type": "Running",
  "duration_minutes": 45,
  "intensity": "moderate",
  "logged_at": "2026-12-08T06:30:00Z"
}
```

**Response (200 OK):**
```json
{
  "id": 1,
  "user_id": 1,
  "exercise_type": "Running",
  "duration_minutes": 45,
  "intensity": "moderate",
  "calories_burned": 450,
  "logged_at": "2026-12-08T06:30:00Z"
}
```

#### Get Today's Workouts
```http
GET /api/workouts/today
Authorization: Bearer <token>
```

**Response (200 OK):**
```json
{
  "workouts": [
    {
      "id": 1,
      "exercise_type": "Running",
      "duration_minutes": 45,
      "intensity": "moderate",
      "calories_burned": 450,
      "logged_at": "2026-12-08T06:30:00Z"
    }
  ],
  "total_calories_burned": 450
}
```

---

### Dashboard

#### Get Dashboard Data
```http
GET /api/dashboard
Authorization: Bearer <token>
```

**Response (200 OK):**
```json
{
  "date": "2026-12-08",
  "user": {
    "id": 1,
    "username": "john_doe"
  },
  "daily_summary": {
    "calories": {
      "consumed": 1850,
      "burned": 450,
      "net": 1400,
      "target": 2500
    },
    "macros": {
      "protein": {
        "value": 120,
        "target": 150,
        "unit": "g"
      },
      "carbs": {
        "value": 240,
        "target": 300,
        "unit": "g"
      },
      "fat": {
        "value": 65,
        "target": 80,
        "unit": "g"
      }
    }
  },
  "recent_activities": [
    {
      "type": "meal",
      "name": "Chicken Breast",
      "value": "150g",
      "timestamp": "2026-12-08T12:30:00Z"
    },
    {
      "type": "workout",
      "name": "Running",
      "value": "45 mins",
      "timestamp": "2026-12-08T06:30:00Z"
    }
  ],
  "recommendations": [
    {
      "priority": "high",
      "message": "Add 30g more protein to meet daily goal. Try Greek yogurt or chicken breast."
    }
  ]
}
```

---

### Chat / ReAct Agent

#### Send Message (REST)
```http
POST /api/chat
Authorization: Bearer <token>
Content-Type: application/json

{
  "message": "Am I on track for weight loss?",
  "user_context": {
    "goal": "weight_loss",
    "target_weight": 75
  }
}
```

**Response (200 OK):**
```json
{
  "id": 1,
  "user_message": "Am I on track for weight loss?",
  "agent_response": "You're on track! Your calorie deficit is 1100 kcal, which should result in ~2.3 lbs weight loss per week.",
  "reasoning_trace": [
    {
      "step": "reason",
      "content": "User asked about weight loss progress. I need to check calories, deficit, and trend."
    },
    {
      "step": "act",
      "tool": "macro_analyzer",
      "params": {"days": 7}
    },
    {
      "step": "observe",
      "result": {"avg_deficit": 1100, "rate": 2.3}
    },
    {
      "step": "conclude",
      "content": "User is on track for 2.3 lbs/week loss"
    }
  ],
  "created_at": "2026-12-08T14:00:00Z"
}
```

#### WebSocket Chat (Real-time Streaming)
```
ws://localhost:8000/ws?token=<access_token>
```

**Send:**
```json
{
  "type": "chat",
  "message": "Am I on track for weight loss?",
  "context": {
    "goal": "weight_loss"
  }
}
```

**Receive (streaming):**
```json
{
  "type": "thinking",
  "content": "Analyzing user's calorie intake and expenditure..."
}

{
  "type": "action",
  "tool": "macro_analyzer",
  "params": {"days": 7}
}

{
  "type": "observation",
  "result": {"avg_deficit": 1100}
}

{
  "type": "response",
  "content": "You're on track! Your calorie deficit is 1100 kcal/day, which should result in ~2.3 lbs weight loss per week."
}
```

---

### Analytics

#### Get Weekly Stats
```http
GET /api/analytics/weekly
Authorization: Bearer <token>
```

**Response (200 OK):**
```json
{
  "week_start": "2026-12-02",
  "week_end": "2026-12-08",
  "daily_stats": [
    {
      "date": "2026-12-02",
      "calories": 2100,
      "protein": 125,
      "carbs": 280,
      "fat": 70,
      "workouts": 1
    }
  ],
  "weekly_averages": {
    "calories": 2050,
    "protein": 120,
    "carbs": 260,
    "fat": 68,
    "workouts": 5
  },
  "trends": {
    "calories": "stable",
    "protein": "increasing",
    "consistency": 71.4
  }
}
```

#### Get Monthly Stats
```http
GET /api/analytics/monthly
Authorization: Bearer <token>
```

**Response (200 OK):**
```json
{
  "month": "2026-12",
  "weekly_stats": [...],
  "monthly_average": {
    "calories": 2075,
    "protein": 118,
    "carbs": 265,
    "fat": 69
  },
  "progress": {
    "weight_loss": {
      "current": 85,
      "start": 90,
      "target": 75,
      "progress_percent": 50
    },
    "consistency": 70.5
  }
}
```

---

## Error Handling

All errors follow this format:

```json
{
  "detail": "Error message describing what went wrong",
  "status": 400,
  "timestamp": "2026-12-08T14:00:00Z"
}
```

### Common Status Codes

| Code | Meaning | Example |
|------|---------|---------|
| 200 | OK | Successful request |
| 201 | Created | Resource created |
| 400 | Bad Request | Invalid parameters |
| 401 | Unauthorized | Missing/invalid token |
| 403 | Forbidden | Insufficient permissions |
| 404 | Not Found | Resource not found |
| 500 | Internal Error | Server error |

---

## Rate Limiting

- **Authenticated requests**: 100 requests/minute
- **WebSocket**: No limit (streaming)

**Headers:**
```
X-RateLimit-Limit: 100
X-RateLimit-Remaining: 95
X-RateLimit-Reset: 1733685600
```

---

## Testing

### Using cURL

```bash
# Register
curl -X POST http://localhost:8000/api/auth/register \
  -H "Content-Type: application/json" \
  -d '{
    "username": "testuser",
    "email": "test@example.com",
    "password": "testpass123"
  }'

# Login
curl -X POST http://localhost:8000/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "username": "testuser",
    "password": "testpass123"
  }'

# Log meal (replace TOKEN with actual token)
curl -X POST http://localhost:8000/api/meals/log \
  -H "Authorization: Bearer TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "food_name": "Chicken Breast",
    "quantity_grams": 150
  }'

# Get dashboard
curl http://localhost:8000/api/dashboard \
  -H "Authorization: Bearer TOKEN"
```

### Using Postman

1. Import this API guide as a collection
2. Set `{{base_url}}` to `http://localhost:8000`
3. Store `{{token}}` from login response
4. Use token in headers for authenticated requests

### Using Flutter HTTP Client

See `lib/services/api_service.dart` for implementation examples.

---

## Versioning

**Current Version**: 1.0.0

API is not yet versioned. Future versions will use `/api/v2/` endpoints.

---

## OpenAPI / Swagger

Auto-generated API documentation available at:

```
http://localhost:8000/docs
```

Also available:
- **ReDoc**: http://localhost:8000/redoc
- **OpenAPI JSON**: http://localhost:8000/openapi.json

---

**Last Updated:** December 8, 2026
