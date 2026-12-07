# Fitness + Nutrition ReAct SaaS - System Design

**Date:** December 7, 2026  
**Author:** Muhammad Uzair  
**Project:** Nutrition ReAct Portfolio  
**Stack:** Flutter (Web + Mobile) + Python/FastAPI + SQLite

---

## 1. Executive Summary

A hybrid SaaS application that uses ReAct (Reason + Act) to provide personalized nutrition and fitness recommendations. Users log workouts and meals, then interact with an AI agent that reasons through their fitness goals and suggests optimizations. The agent streams real-time reasoning traces to create transparency and trust.

**Key Features:**
- Real-time ReAct agent with 6 specialized tools
- Dashboard with daily summary and recommendations
- Chat interface showing agent reasoning steps
- Polished Flutter UI for web and mobile
- Integration with USDA and Spoonacular APIs for real nutrition data

---

## 2. Architecture Overview

### 2.1 Three-Layer Architecture

**Backend (Python/FastAPI):**
- ReAct agent orchestration engine
- 6 core tools with API integrations
- WebSocket support for real-time streaming
- SQLite persistence layer
- Request validation and error handling

**Frontend (Flutter):**
- Cross-platform (web + mobile) UI
- 4-tab navigation (Dashboard, Chat, Logging, Analytics)
- Real-time streaming UI for reasoning traces
- API integration for search/autocomplete

**Data Layer:**
- SQLite database (portable, single-file)
- Schema: Users, Workouts, Meals, ChatHistory
- Local caching for API responses

### 2.2 High-Level Flow

```
User Input (Workout/Meal/Question)
    ↓
Frontend sends to Backend via REST/WebSocket
    ↓
ReAct Agent Loop Begins:
  - Reason about the problem
  - Call appropriate tools (stream updates to frontend)
  - Observe results
  - Decide next action or conclude
    ↓
Backend streams reasoning steps in real-time
    ↓
Frontend displays reasoning + final recommendation
    ↓
Result persisted in ChatHistory + user sees insight
```

---

## 3. ReAct Agent & Tools

### 3.1 The ReAct Loop

The agent follows a structured reasoning loop:

1. **Reason:** Analyze the user's question/goal and plan next steps
2. **Act:** Call a tool to get information or perform computation
3. **Observe:** Receive tool result
4. **Reflect:** Update understanding based on result
5. **Repeat or Conclude:** Loop back or generate final answer

**Example Interaction:**
- User: "I did a 90-minute run and ate 2000 calories. Am I on track for muscle gain?"
- Agent (Reason): "I need to: get user's goal, calculate calories burned, check macros, compare to needs"
- Agent (Act): Call Calorie Calculator → 1200 calories burned
- Agent (Observe): "Calorie balance is +800 (good surplus for muscle)"
- Agent (Reason): "But I need to check protein..."
- Agent (Act): Call Macro Analyzer → 60g protein, need 150g
- Agent (Reflect): "Protein is the limiting factor"
- Agent (Act): Call Recommendation Engine → Suggest high-protein meals
- Agent (Conclude): "You're on track for calories but need 90g more protein. Try: Greek yogurt, chicken breast, protein shake"

### 3.2 The 6 Tools

| Tool | Purpose | Data Source | Use Case |
|------|---------|-------------|----------|
| **Nutrition Lookup** | Search food database, get macros/calories | USDA FoodData Central API | User logs a meal, agent needs nutritional details |
| **Calorie Calculator** | Estimate calories burned from exercise | Formula-based (open-source) | Agent calculates workout intensity impact |
| **Macro Analyzer** | Break down macros, compare to daily targets | SQLite + local calculation | Agent analyzes if user met protein/carb/fat goals |
| **Recommendation Engine** | Suggest meal swaps/additions based on gaps | Spoonacular API (recipes) | Agent finds specific meals to fix nutritional gaps |
| **Trend Analyzer** | Calculate weekly/monthly patterns | SQLite queries | Agent identifies long-term patterns (consistency, progress) |
| **Meal Suggester** | Generate personalized meal plans | Spoonacular + reasoning | Agent creates full-day meal plan based on goals |

### 3.3 Tool Implementation

Each tool is a Python function with:
- **Input validation:** Ensure parameters are valid
- **API call:** Fetch external data or query database
- **Result formatting:** Standardize output for agent reasoning
- **Error handling:** Graceful fallbacks if API unavailable

```python
# Example tool
def nutrition_lookup(food_name: str) -> dict:
    """
    Look up nutritional info for a food.
    Returns: {
        'name': str,
        'calories': int,
        'protein': float,
        'carbs': float,
        'fat': float
    }
    """
    # Call USDA API or SQLite cache
    # Return standardized result
```

---

## 4. Backend Structure (FastAPI)

### 4.1 Project Layout

```
nutrition-react-backend/
├── main.py                      # FastAPI app, WebSocket handler
├── requirements.txt             # Dependencies
├── agent/
│   ├── __init__.py
│   ├── react_loop.py           # Core ReAct orchestration
│   ├── tools.py                # All 6 tools implementation
│   ├── prompts.py              # System prompt, thinking templates
│   └── llm_client.py           # LLM API client (Google Gemini)
├── integrations/
│   ├── __init__.py
│   ├── usda_api.py             # USDA FoodData Central
│   ├── spoonacular_api.py      # Recipe/meal recommendations
│   └── calorie_math.py         # Calorie burn formulas
├── database/
│   ├── __init__.py
│   ├── models.py               # SQLAlchemy ORM models
│   └── db.py                   # Database connection, init
├── schemas/
│   ├── __init__.py
│   └── schemas.py              # Pydantic request/response models
├── routes/
│   ├── __init__.py
│   ├── chat.py                 # Chat/ReAct endpoints
│   ├── workouts.py             # Workout logging
│   ├── meals.py                # Meal logging
│   └── dashboard.py            # Dashboard summary
├── config.py                   # Settings, API keys
└── utils/
    ├── __init__.py
    └── logger.py               # Logging configuration
```

### 4.2 Core Endpoints

**WebSocket Chat (Real-time Streaming):**
```
POST /ws/chat
- Opens WebSocket connection
- Sends user message
- Backend streams reasoning steps in real-time
- Frontend displays each step as it arrives
- Connection closes when response complete
```

**REST API:**
```
POST /api/workouts          # Log a workout
POST /api/meals             # Log a meal
GET /api/dashboard          # Get today's summary
GET /api/analytics          # Get weekly trends
GET /api/meal-search?q=...  # Search USDA database (for autocomplete)
POST /api/chat              # Non-streaming chat (fallback)
```

### 4.3 Database Schema

**Users Table**
```sql
CREATE TABLE users (
  id INTEGER PRIMARY KEY,
  email TEXT UNIQUE,
  name TEXT,
  age INTEGER,
  fitness_goal TEXT,  -- 'muscle_gain', 'fat_loss', 'maintenance'
  calorie_target INTEGER,
  protein_target_g FLOAT,
  created_at TIMESTAMP
);
```

**Workouts Table**
```sql
CREATE TABLE workouts (
  id INTEGER PRIMARY KEY,
  user_id INTEGER,
  type TEXT,              -- 'cardio', 'strength', 'yoga', etc.
  duration_minutes INTEGER,
  intensity TEXT,         -- 'light', 'moderate', 'high'
  date DATE,
  created_at TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id)
);
```

**Meals Table**
```sql
CREATE TABLE meals (
  id INTEGER PRIMARY KEY,
  user_id INTEGER,
  food_name TEXT,
  calories INTEGER,
  protein_g FLOAT,
  carbs_g FLOAT,
  fat_g FLOAT,
  date DATE,
  created_at TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id)
);
```

**ChatHistory Table**
```sql
CREATE TABLE chat_history (
  id INTEGER PRIMARY KEY,
  user_id INTEGER,
  user_message TEXT,
  agent_response TEXT,
  reasoning_steps TEXT,   -- JSON array of reasoning trace
  date TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id)
);
```

### 4.4 API Response Format (Streaming)

WebSocket messages sent in real-time:
```json
{
  "type": "reasoning",
  "step": 1,
  "content": "🧠 Analyzing your fitness data...",
  "timestamp": "2026-12-07T16:45:00Z"
}
```

```json
{
  "type": "tool_call",
  "tool": "CalorieCalculator",
  "input": {"duration": 90, "type": "running", "intensity": "high"}
}
```

```json
{
  "type": "tool_result",
  "tool": "CalorieCalculator",
  "result": {"calories_burned": 1200}
}
```

```json
{
  "type": "final_response",
  "content": "Based on your 90-minute run (1200 cal burned) and 2000 cal eaten, you're in a 800-calorie surplus—excellent for muscle gain! However, you only consumed 60g protein. For optimal muscle growth, aim for 150g. Try adding Greek yogurt (20g), chicken breast (35g), and a protein shake (25g).",
  "recommendation": "High-protein meals for muscle gain"
}
```

---

## 5. Frontend Structure (Flutter)

### 5.1 Widget Hierarchy

```
MyApp
├── Home (Stateful)
│   ├── BottomNavBar (Dashboard, Chat, Logging, Analytics)
│   ├── DashboardTab
│   │   ├── SummaryCards (Calories, Macros, Workout)
│   │   ├── RecommendationCard
│   │   └── QuickActionButtons
│   ├── ChatTab
│   │   ├── ChatBubbles (User + Agent with streaming)
│   │   ├── ReasoningStepsList (Real-time updates)
│   │   └── MessageInput
│   ├── LoggingTab
│   │   ├── WorkoutLogger
│   │   ├── MealLogger (with USDA search)
│   │   └── RecentEntries
│   └── AnalyticsTab
│       ├── WeeklyCharts (Calories, Macros, Consistency)
│       └── ProgressIndicators
```

### 5.2 The 4 Tabs

**1. Dashboard Tab**
- Summary cards showing: Total calories (progress bar), Macros (pie chart), Workout completed (checkmark), Protein intake (bar)
- Latest recommendation card (from ReAct agent)
- Quick action buttons: "Log Workout", "Log Meal", "Ask AI"
- Empty state if no data yet

**2. Chat Tab (The ReAct Interface)**
- Message history (bubbles: user right-aligned, agent left-aligned)
- Reasoning steps displayed as agent thinks (gray bubbles that appear in real-time)
  - Each step shows as it arrives from WebSocket
  - Tool calls highlighted (yellow background)
  - Tool results highlighted (blue background)
- Final recommendation in bold/highlighted at end
- Input field at bottom with send button
- Timestamps on each message

**3. Logging Tab**
- **Workout Logger:**
  - Dropdown menu: Cardio, Strength, Yoga, Sports, Other
  - Duration input (minutes)
  - Intensity slider: Light → Moderate → High
  - Add button, Success snackbar
- **Meal Logger:**
  - Search box (hits USDA API in real-time, shows suggestions as you type)
  - Autocomplete results (image + name + calories)
  - Quantity input (grams or servings)
  - Add button
- **Recent Entries:**
  - List of last 5 workouts/meals logged
  - Delete button (with confirmation)

**4. Analytics Tab**
- **Weekly Summary:**
  - Line chart: Daily calorie intake vs target (Chart.js)
  - Stacked bar chart: Protein/Carbs/Fat breakdown
  - Consistency score (% days on track)
- **Progress Indicators:**
  - Calorie average vs target
  - Macro average vs target
  - Workout frequency (avg workouts/week)
- **Switch between views:** Weekly, Monthly, All-time

### 5.3 Shared Components

**AppBar:**
- Logo/app name on left
- User profile icon on right (settings, logout)

**Loading Indicator:**
- Spinner during API calls
- Text: "Agent is thinking..."

**Error Dialog:**
- If API fails, show user-friendly message
- "Couldn't fetch nutrition data. Try again?" with Retry button

**Snackbar Notifications:**
- "Workout logged!" (green)
- "Meal added!" (green)
- "Error loading data" (red)

### 5.4 Key Libraries

```yaml
dependencies:
  flutter: sdk: flutter
  http: ^1.1.0           # HTTP requests
  web_socket_channel:    # WebSocket for chat streaming
  chart_flutter: ^4.1.0  # Charts for analytics
  provider: ^6.0.0       # State management
  sqlite3_flutter_libs:  # SQLite for local data
  intl: ^0.18.0          # Date formatting
```

---

## 6. Data Flow & Integration

### 6.1 Complete User Journey

**Scenario:** User logs workout + meal, then asks AI for advice

1. **User opens app** → Dashboard loads from SQLite (cached data)
2. **User logs workout** → Frontend POST `/api/workouts` → Backend stores → SQLite updated → Dashboard re-queries
3. **User logs meal** → Frontend searches USDA API as they type → User selects → Frontend POST `/api/meals` → Backend enriches with nutrition data → SQLite updated
4. **Dashboard updates in real-time** → Totals recalculate (1200 cal burned, 1800 cal eaten, 60g protein)
5. **User opens Chat** → "Should I eat more protein?"
6. **Frontend opens WebSocket** to `POST /ws/chat` → Sends message
7. **Backend ReAct loop starts:**
   - LLM reasons: "Need to check user's goal and protein status"
   - Calls Macro Analyzer tool (queries SQLite: user has 60g, needs 150g)
   - Backend streams: `{"type": "tool_result", "content": "60g protein (need 150g)"}`
   - LLM reasons: "Need to suggest high-protein foods"
   - Calls Recommendation Engine (hits Spoonacular API for recipes)
   - Backend streams: `{"type": "tool_result", "content": "Suggested 5 meals..."}`
   - LLM generates final answer
   - Backend streams: `{"type": "final_response", "content": "Yes, add 90g protein. Try..."}`
8. **Frontend displays reasoning** step-by-step as WebSocket messages arrive
9. **User sees:** Agent thinking → Tool calls → Results → Final answer
10. **ChatHistory stored** in SQLite for future reference

### 6.2 External API Integrations

**USDA FoodData Central API**
- Used by: Nutrition Lookup tool, Meal Logger (autocomplete)
- Free tier: 2 req/second (more than enough)
- Response: Nutrition facts (calories, protein, carbs, fat, fiber)
- Caching: Store results locally for 7 days

**Spoonacular API**
- Used by: Recommendation Engine, Meal Suggester
- Free tier: 150 points/day (1 recipe search = ~1 point, plenty)
- Response: Recipe ID, title, nutrition, ingredients
- Fallback: If quota exhausted, use generic recommendations

**LLM API (Google Gemini)**
- Used by: ReAct agent reasoning
- Free tier: 60 requests/minute (Gemini 1.5 Flash or Pro)
- Streaming: Use Gemini's streaming API to send reasoning traces back to frontend
- Fallback: If quota exhausted, use cached recommendations or simple rule-based response

### 6.3 Error Handling Strategy

| Scenario | Handling |
|----------|----------|
| USDA API down | Show cached data or generic "Nutrition data unavailable" |
| Spoonacular down | Agent falls back to generic high-protein recommendations |
| LLM API rate limit | Queue request and retry, show "Processing..." to user |
| Database error | Show error dialog, suggest refreshing app |
| Network loss | Queue chat message, retry when connection restored |

---

## 7. Data Persistence & Caching

**Local SQLite Database:**
- Stores all user data (workouts, meals, chat history)
- No internet required for reviewing past data
- Syncs with backend on app start (optional cloud sync for portfolio v2)

**API Response Caching:**
- USDA nutrition results cached 7 days
- Spoonacular recipes cached 30 days
- Dashboard summaries cached 1 hour

---

## 8. Security & Privacy

**Authentication (MVP):**
- Simple username/password (SQLite)
- JWT tokens in headers for API requests
- WebSocket authenticated via token in URL query param

**Data Privacy:**
- No third-party analytics or tracking
- API keys stored in `config.py` (not in git)
- User data never shared with USDA/Spoonacular beyond necessary API calls

---

## 9. Testing Strategy

**Unit Tests:**
- Test each tool independently (mock API responses)
- Test ReAct loop logic (ensure correct tool selection)
- Test database models (CRUD operations)

**Integration Tests:**
- Test full user journey (log workout → log meal → chat → verify database)
- Test WebSocket streaming (ensure messages arrive in correct order)

**Manual Testing:**
- Test on web (Chrome)
- Test on mobile (iOS simulator, Android emulator)
- Test with real API data (USDA, Spoonacular)

---

## 10. Deployment & Hosting

**Backend:**
- FastAPI server (can run locally or on Heroku/Railway)
- Requires: Python 3.10+, API keys for USDA & Spoonacular

**Frontend:**
- Flutter web: Deploy to Firebase Hosting or Netlify
- Flutter mobile: Distribute via TestFlight (iOS) or Google Play (Android)

**Database:**
- SQLite: Bundled with app (mobile) or on server (web)
- For multi-user cloud version: PostgreSQL

---

## 11. Success Criteria

**Portfolio Success:**
- ✅ Working ReAct agent (visible reasoning traces)
- ✅ Polished Flutter UI (web + mobile)
- ✅ Real API integrations (USDA, Spoonacular)
- ✅ Chat interface with real-time streaming
- ✅ Dashboard showing meaningful data
- ✅ Demo video or screenshot portfolio

**Technical:**
- ✅ All 6 tools implemented and tested
- ✅ Zero backend crashes in demo
- ✅ <2s latency for chat response (including LLM)
- ✅ Works offline (cached data)

---

## 12. Future Enhancements (Post-MVP)

- Cloud sync for user data across devices
- Social sharing (compare progress with friends)
- Wearable integration (Apple Watch, Fitbit)
- Voice input for logging
- Meal photos → automatic nutrition recognition (CV)
- Advanced ReAct chains (multi-step meal planning)
- Subscription tiers (premium features)

---

## 13. Glossary

- **ReAct:** Reasoning + Action framework for LLM agents
- **Tool:** A function an agent can call (Calorie Calculator, Nutrition Lookup, etc.)
- **WebSocket:** Bi-directional communication for real-time streaming
- **Streaming:** Sending data piece-by-piece as it's generated (vs. waiting for complete response)
- **Macro:** Macronutrient (Protein, Carbs, Fat)

---

**Next Step:** Proceed to implementation planning with writing-plans skill.
