# Nutrition + Fitness ReAct SaaS

A hybrid SaaS application that uses ReAct (Reason + Act) to provide personalized nutrition and fitness recommendations. Users log workouts and meals, then interact with an AI agent that reasons through their fitness goals and suggests optimizations. The agent streams real-time reasoning traces to create transparency and trust.

**Tech Stack:** Flutter (Web + Mobile) + Python/FastAPI + SQLite

---

## Table of Contents

1. [Features](#features)
2. [Project Structure](#project-structure)
3. [Architecture Overview](#architecture-overview)
4. [Setup Instructions](#setup-instructions)
5. [Running the Application](#running-the-application)
6. [Backend Configuration](#backend-configuration)
7. [Frontend Configuration](#frontend-configuration)
8. [API Documentation](#api-documentation)
9. [Demo Walkthrough](#demo-walkthrough)
10. [Troubleshooting](#troubleshooting)
11. [Development](#development)

---

## Features

### For Users

- **Dashboard**: Daily macro summary (calories, protein, carbs, fat) with real-time updates
- **AI Chat Interface**: Ask questions about nutrition and fitness; agent reasons through your goals
- **Activity Logging**: Log meals and workouts with automatic nutritional analysis
- **Analytics**: Track weekly trends, progress toward goals, and historical data
- **Cross-Platform**: Web (desktop/tablet) and mobile (iOS/Android) support

### For the AI Agent

- **Real-time ReAct Loop**: Transparent reasoning with 6 specialized tools
- **6 Core Tools**:
  1. **Nutrition Lookup**: Search USDA database for detailed food macros
  2. **Calorie Calculator**: Estimate calories burned based on exercise type/duration
  3. **Macro Analyzer**: Analyze daily macronutrient distribution against targets
  4. **Recommendation Engine**: Suggest meal swaps and additions using Spoonacular API
  5. **Trend Analyzer**: Calculate weekly/monthly patterns from historical data
  6. **Meal Suggester**: Generate personalized meal plans based on goals

---

## Project Structure

```
Nutrition ReAct/
├── nutrition-react-backend/          # Python FastAPI backend
│   ├── main.py                       # FastAPI app entry point
│   ├── requirements.txt              # Python dependencies
│   ├── config.py                     # Configuration
│   ├── database/
│   │   ├── models.py                 # SQLAlchemy ORM models
│   │   └── db.py                     # Database initialization
│   ├── routes/
│   │   └── auth.py                   # Authentication endpoints
│   ├── schemas/
│   │   └── schemas.py                # Pydantic request/response models
│   ├── utils/
│   │   └── auth.py                   # JWT token utilities
│   ├── tests/
│   │   └── test_auth.py              # Authentication tests
│   ├── agent/                        # ReAct agent implementation (ready for expansion)
│   │   ├── react_loop.py             # Core ReAct orchestration
│   │   ├── tools.py                  # 6 tools implementation
│   │   ├── prompts.py                # System prompts
│   │   └── llm_client.py             # LLM API client
│   └── integrations/                 # External API clients
│       ├── usda_api.py               # USDA FoodData Central
│       ├── spoonacular_api.py        # Recipe/meal recommendations
│       └── calorie_math.py           # Calorie burn formulas
│
├── nutrition-react-flutter/          # Flutter frontend
│   ├── lib/
│   │   ├── main.dart                 # App entry & navigation
│   │   ├── config/
│   │   │   └── api_config.dart       # API configuration
│   │   ├── screens/
│   │   │   ├── dashboard_screen.dart
│   │   │   ├── chat_screen.dart
│   │   │   ├── logging_screen.dart
│   │   │   └── analytics_screen.dart
│   │   ├── services/                 # API & WebSocket services
│   │   ├── models/                   # Data models
│   │   └── widgets/                  # Reusable components
│   ├── test/
│   ├── pubspec.yaml                  # Flutter dependencies
│   └── README_FLUTTER.md             # Flutter-specific guide
│
├── docs/                             # Documentation
│   └── superpowers/
│       └── specs/
│           └── 2026-12-07-fitness-nutrition-react-design.md
│
└── README.md                         # This file
```

---

## Architecture Overview

### Three-Layer Architecture

```
┌─────────────────────────────────┐
│   Flutter UI Layer (Web/Mobile) │  ← Dashboard, Chat, Logging, Analytics
├─────────────────────────────────┤
│   FastAPI Backend (Python)      │  ← ReAct Agent, Tools, Authentication
├─────────────────────────────────┤
│   SQLite Database               │  ← Users, Meals, Workouts, ChatHistory
└─────────────────────────────────┘
```

### Data Flow

```
User Input (Workout/Meal/Question)
    ↓
Flutter Frontend sends via REST/WebSocket
    ↓
FastAPI Backend receives request
    ↓
ReAct Agent Loop:
    - Reason: Analyze problem & plan
    - Act: Call appropriate tool
    - Observe: Receive tool result
    - Reflect: Update understanding
    - Loop or Conclude
    ↓
Backend streams reasoning steps to frontend in real-time
    ↓
Flutter displays reasoning + final recommendation
    ↓
Result persisted in SQLite database
```

---

## Setup Instructions

### Prerequisites

#### Backend Requirements
- Python 3.10 or higher
- pip (Python package manager)
- SQLite3 (usually included with Python)

#### Frontend Requirements
- Flutter SDK (3.0.0 or higher)
- Dart (included with Flutter)
- Chrome/Safari/Firefox for web testing

#### External API Keys (Optional but recommended)
- **USDA FoodData Central API Key** (free, for food database)
  - Sign up: https://fdc.nal.usda.gov/api-key-signup.html
- **Spoonacular API Key** (free tier available, for recipes)
  - Sign up: https://spoonacular.com/food-api
- **Google Gemini API Key** (for LLM reasoning)
  - Sign up: https://ai.google.dev/

### Step 1: Clone & Navigate

```bash
git clone <repository-url>
cd "Nutrition ReAct"
```

### Step 2: Set Up Backend

1. Navigate to backend directory:
   ```bash
   cd nutrition-react-backend
   ```

2. Create virtual environment:
   ```bash
   python3 -m venv venv
   source venv/bin/activate  # On Windows: venv\Scripts\activate
   ```

3. Install dependencies:
   ```bash
   pip install -r requirements.txt
   ```

4. Create `.env` file (copy template):
   ```bash
   cat > .env << 'EOF'
   DATABASE_URL=sqlite:///./nutrition_react.db
   JWT_SECRET_KEY=your-secret-key-here-change-in-production
   USDA_API_KEY=your-usda-key-here
   SPOONACULAR_API_KEY=your-spoonacular-key-here
   GEMINI_API_KEY=your-gemini-key-here
   EOF
   ```

5. Initialize database:
   ```bash
   python main.py --init-db
   ```

### Step 3: Set Up Frontend

1. Navigate to Flutter directory:
   ```bash
   cd nutrition-react-flutter
   ```

2. Get dependencies:
   ```bash
   flutter pub get
   ```

3. Create `.env` file (optional for Flutter):
   ```bash
   cat > .env << 'EOF'
   BACKEND_URL=http://localhost:8000
   USDA_API_KEY=your-usda-key-here
   SPOONACULAR_API_KEY=your-spoonacular-key-here
   EOF
   ```

---

## Running the Application

### Option 1: Backend Only (Server Mode)

1. Start the backend:
   ```bash
   cd nutrition-react-backend
   source venv/bin/activate
   python main.py
   ```
   
   Backend runs on `http://localhost:8000`
   - API Docs: `http://localhost:8000/docs` (Swagger UI)
   - Health Check: `http://localhost:8000/health`

### Option 2: Full Stack (Backend + Flutter Web)

**Terminal 1 - Start Backend:**
```bash
cd nutrition-react-backend
source venv/bin/activate
python main.py
```

**Terminal 2 - Start Flutter Web:**
```bash
cd nutrition-react-flutter
flutter run -d chrome
```

Flutter web app will open in Chrome at `http://localhost:5000` (or similar)

### Option 3: Mobile Development

**iOS Simulator:**
```bash
cd nutrition-react-flutter
flutter run -d iPhone
```

**Android Emulator:**
```bash
cd nutrition-react-flutter
flutter run -d emulator-5554
```

**Physical Device:**
1. Connect device via USB
2. Enable Developer Mode
3. Run: `flutter run`

---

## Backend Configuration

### Environment Variables

Create `.env` in `nutrition-react-backend/`:

| Variable | Description | Default | Required |
|----------|-------------|---------|----------|
| `DATABASE_URL` | SQLite connection string | `sqlite:///./nutrition_react.db` | No |
| `JWT_SECRET_KEY` | Secret key for JWT tokens | Auto-generated | Yes (production) |
| `DEBUG` | Enable debug mode | `False` | No |
| `CORS_ORIGINS` | Allowed CORS origins | `["http://localhost:3000"]` | No |
| `USDA_API_KEY` | USDA database API key | - | Optional |
| `SPOONACULAR_API_KEY` | Recipe API key | - | Optional |
| `GEMINI_API_KEY` | Google Gemini LLM key | - | Optional |

### Database Schema

```sql
-- Users table
CREATE TABLE users (
    id INTEGER PRIMARY KEY,
    username TEXT UNIQUE NOT NULL,
    email TEXT UNIQUE NOT NULL,
    password_hash TEXT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Meals table
CREATE TABLE meals (
    id INTEGER PRIMARY KEY,
    user_id INTEGER NOT NULL,
    food_name TEXT NOT NULL,
    quantity_grams INTEGER NOT NULL,
    calories FLOAT,
    protein FLOAT,
    carbs FLOAT,
    fat FLOAT,
    logged_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id)
);

-- Workouts table
CREATE TABLE workouts (
    id INTEGER PRIMARY KEY,
    user_id INTEGER NOT NULL,
    exercise_type TEXT NOT NULL,
    duration_minutes INTEGER NOT NULL,
    intensity TEXT,
    calories_burned FLOAT,
    logged_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id)
);

-- Chat history table
CREATE TABLE chat_history (
    id INTEGER PRIMARY KEY,
    user_id INTEGER NOT NULL,
    user_message TEXT NOT NULL,
    agent_response TEXT NOT NULL,
    reasoning_trace TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id)
);
```

### Starting the Backend

```bash
# From nutrition-react-backend directory
python main.py
```

This starts:
- FastAPI server on `http://localhost:8000`
- SQLite database auto-initialization
- WebSocket endpoint at `/ws`
- Swagger UI at `/docs`

---

## Frontend Configuration

### Environment Variables

Create `.env` in `nutrition-react-flutter/`:

| Variable | Description | Default |
|----------|-------------|---------|
| `BACKEND_URL` | Backend API base URL | `http://localhost:8000` |
| `WS_URL` | WebSocket URL | `ws://localhost:8000/ws` |
| `USDA_API_KEY` | USDA database key | - |
| `SPOONACULAR_API_KEY` | Recipe API key | - |

### Responsive Layout Testing

Flutter automatically adapts based on screen size:

- **Mobile** (< 600px): Bottom nav bar
- **Tablet** (600px - 1024px): Side nav rail
- **Desktop** (> 1024px): Side nav rail + wider content

**Test in Chrome DevTools:**
1. Open DevTools (F12)
2. Click device toggle (top-left)
3. Select "iPhone" or custom dimensions
4. Verify all 4 tabs render correctly

---

## API Documentation

### Backend API Endpoints

**Health Check:**
```bash
GET /health
```
Response: `{"status": "healthy"}`

**Authentication:**
```bash
POST /api/auth/register
{
  "username": "john_doe",
  "email": "john@example.com",
  "password": "secure_password"
}

POST /api/auth/login
{
  "username": "john_doe",
  "password": "secure_password"
}
Response: {"access_token": "jwt_token", "token_type": "bearer"}
```

**Log Meal:**
```bash
POST /api/meals/log
Authorization: Bearer <token>
{
  "food_name": "Chicken Breast",
  "quantity_grams": 150,
  "logged_at": "2026-12-08T12:00:00Z"
}
Response:
{
  "id": 1,
  "food_name": "Chicken Breast",
  "calories": 165,
  "protein": 31.0,
  "carbs": 0,
  "fat": 3.6
}
```

**Log Workout:**
```bash
POST /api/workouts/log
Authorization: Bearer <token>
{
  "exercise_type": "Running",
  "duration_minutes": 45,
  "intensity": "moderate"
}
Response:
{
  "id": 1,
  "exercise_type": "Running",
  "calories_burned": 450,
  "duration_minutes": 45
}
```

**Get Dashboard:**
```bash
GET /api/dashboard
Authorization: Bearer <token>
Response:
{
  "daily_calories": 1850,
  "daily_protein": 120,
  "daily_carbs": 240,
  "daily_fat": 65,
  "recent_activities": [...]
}
```

**Chat (WebSocket):**
```
ws://localhost:8000/ws?token=<jwt_token>

Send: {"message": "Am I on track for weight loss?"}
Receive: {"thinking": "...", "action": "...", "response": "..."}
```

### Response Format

All responses follow this format:

```json
{
  "success": true,
  "data": {...},
  "error": null,
  "timestamp": "2026-12-08T12:00:00Z"
}
```

---

## Demo Walkthrough

### 1. User Registration & Login

**Step 1:** Launch Flutter web app
```bash
cd nutrition-react-flutter
flutter run -d chrome
```

**Step 2:** You see a login screen (not yet implemented in this scaffold)
- Tap "Sign Up"
- Enter username, email, password
- Backend creates user record

**Step 3:** Login with credentials
- Tap "Login"
- Backend validates & returns JWT token
- Token stored locally for future requests

### 2. Dashboard Overview

**After login, you see the Dashboard tab:**
- **Daily Summary**: Shows totals for calories, protein, carbs, fat
- **Recent Activity**: Lists recent meals and workouts
- **Recommendations**: AI-generated insights (e.g., "Add 30g more protein")

### 3. Logging Meals

**Step 1:** Navigate to "Logging" tab
- Select "Log Meal" button
- Enter food name (e.g., "Chicken Breast")
- Enter quantity in grams (e.g., 150)
- Enter time (auto-filled with current time)

**Step 2:** Tap "Log Meal"
- Frontend sends request to backend: `POST /api/meals/log`
- Backend queries USDA API or database for nutritional info
- Response includes calories, protein, carbs, fat
- Meal saved to SQLite database
- Dashboard updates automatically

### 4. Logging Workouts

**Step 1:** Navigate to "Logging" tab
- Select "Log Workout" button
- Enter exercise type (e.g., "Running")
- Enter duration in minutes (e.g., 45)
- Select intensity (e.g., "moderate")

**Step 2:** Tap "Log Workout"
- Frontend sends request to backend: `POST /api/workouts/log`
- Backend calculates calories burned using formulas
- Workout saved to database
- Dashboard updates

### 5. Chat with AI Agent

**Step 1:** Navigate to "Chat" tab
- See initial greeting from AI

**Step 2:** Ask a question
```
"I did a 90-minute run and ate 2000 calories. Am I on track for muscle gain?"
```

**Step 3:** Backend ReAct Agent Reasons
1. **Reason**: "I need user's goal, calorie burn, macro breakdown, protein intake"
2. **Act**: Calls "Calorie Calculator" tool → Returns 1200 kcal burned
3. **Observe**: "Calorie balance is +800 (good surplus)"
4. **Reason**: "But protein might be limiting..."
5. **Act**: Calls "Macro Analyzer" → Returns 60g protein (need 150g)
6. **Reflect**: "Protein is the limiting factor"
7. **Act**: Calls "Recommendation Engine" → Suggests Greek yogurt, chicken, protein shake
8. **Conclude**: Sends recommendation back to frontend

**Step 4:** Frontend displays reasoning steps as they arrive (via WebSocket)
- Shows each "Thinking", "Acting", "Observing" step in real-time
- Final recommendation appears at bottom

### 6. Analytics & Trends

**Step 1:** Navigate to "Analytics" tab
- See weekly summary stats
- View average calories, protein, carbs, fat per day
- See number of workouts this week

**Step 2:** View trends
- Chart shows calories over past 7 days (placeholder in scaffold)
- Trends component identifies patterns

**Step 3:** View goal progress
- Progress bars for weight loss, muscle gain, consistency
- Detailed breakdown of progress toward goals

---

## Troubleshooting

### Backend Issues

**"ModuleNotFoundError: No module named 'fastapi'"**
```bash
# Solution: Install dependencies
pip install -r requirements.txt
```

**"sqlite3.OperationalError: cannot open database"**
```bash
# Solution: Initialize database
python main.py --init-db
```

**"Cannot connect to USDA API"**
- Verify `USDA_API_KEY` is set in `.env`
- Check internet connection
- Confirm API key is valid at https://fdc.nal.usda.gov/api-key-signup.html

**"WebSocket connection refused"**
- Ensure backend is running: `python main.py`
- Check WebSocket endpoint: `ws://localhost:8000/ws`
- Verify no firewall blocking port 8000

### Frontend Issues

**"Cannot connect to backend"**
```bash
# Solution: Verify backend URL
# Check lib/config/api_config.dart has correct baseUrl
# Ensure backend is running on correct port
```

**"Flutter build web fails"**
```bash
# Solution: Clean and rebuild
flutter clean
flutter pub get
flutter build web --release
```

**"Layout looks wrong on mobile"**
- Test with actual device or emulator
- Use Flutter DevTools: `flutter pub global run devtools`
- Verify responsive breakpoints in `lib/main.dart`

**"WebSocket handshake failed"**
- Check CORS settings in backend
- Verify token is passed in WebSocket auth
- Check browser console for errors

### Common Port Conflicts

**Port 8000 already in use:**
```bash
# Find process using port
lsof -i :8000  # macOS/Linux
netstat -ano | findstr :8000  # Windows

# Kill process
kill -9 <PID>  # macOS/Linux
taskkill /PID <PID> /F  # Windows

# Or use different port
python main.py --port 8001
```

**Port 5000 already in use (Flutter web):**
```bash
flutter run -d chrome --port=5001
```

---

## Development

### Project Goals

This is a **portfolio project** demonstrating:
1. Full-stack development (Flutter + FastAPI + SQLite)
2. AI/ML integration (ReAct agent with reasoning)
3. Real-time systems (WebSocket streaming)
4. Cross-platform development (web + mobile)
5. Responsive UI design
6. API integration (USDA, Spoonacular, Gemini)

### Tech Stack Rationale

| Component | Technology | Why |
|-----------|-----------|-----|
| Backend | FastAPI (Python) | Fast, modern, great for async/WebSocket |
| Frontend | Flutter | Cross-platform, beautiful UI, hot reload |
| Database | SQLite | Portable, single-file, perfect for demos |
| AI | Google Gemini | Powerful reasoning, streaming support |
| APIs | USDA, Spoonacular | Real nutrition data, free APIs available |

### Next Steps (Future Enhancements)

- [ ] Implement full ReAct agent loop in backend
- [ ] Add authentication UI to Flutter frontend
- [ ] Integrate USDA & Spoonacular APIs
- [ ] Implement WebSocket chat streaming
- [ ] Add data visualization charts
- [ ] Mobile app store deployment
- [ ] User preferences & goals management
- [ ] Social features (share goals, meal plans)
- [ ] Integration with wearables (Apple Health, Google Fit)

### Contributing

1. Create feature branch: `git checkout -b feature/my-feature`
2. Make changes and test
3. Commit: `git commit -am 'Add feature'`
4. Push: `git push origin feature/my-feature`
5. Create Pull Request

### Code Style

- **Dart/Flutter**: Follow [Flutter style guide](https://github.com/google/style-guide)
- **Python**: Follow [PEP 8](https://www.python.org/dev/peps/pep-0008/)
- Use meaningful variable names
- Add comments for complex logic
- Write tests for new features

---

## License

Proprietary - Nutrition ReAct Portfolio Project

---

## Support & Questions

For issues or questions:
1. Check [Troubleshooting](#troubleshooting) section
2. Review API docs at `http://localhost:8000/docs`
3. Check Flutter docs: https://flutter.dev/docs
4. Check FastAPI docs: https://fastapi.tiangolo.com/

---

**Last Updated:** December 8, 2026  
**Project Status:** MVP with responsive Flutter UI + Working FastAPI backend
