# Running Nutrition ReAct SaaS Locally

## Prerequisites
- Python 3.10+
- Flutter (for frontend)
- Git

## Backend Setup (Local Machine)

```bash
# 1. Navigate to backend directory
cd nutrition-react-backend

# 2. Create virtual environment (recommended)
python -m venv venv
source venv/bin/activate  # On Windows: venv\Scripts\activate

# 3. Install dependencies
pip install -r requirements.txt

# 4. Create .env file with API keys
cat > .env << 'ENDENV'
DATABASE_URL=sqlite:///./nutrition_react.db
GEMINI_API_KEY=your_gemini_key_here
USDA_API_KEY=your_usda_key_here
SPOONACULAR_API_KEY=your_spoonacular_key_here
SECRET_KEY=dev-secret-key
DEBUG=true
ENDENV

# 5. Run the server
python main.py

# Server will start on http://localhost:8000
# Health check: curl http://localhost:8000/health
```

## Frontend Setup (Local Machine - Another Terminal)

```bash
# 1. Navigate to frontend directory
cd nutrition-react-app

# 2. Install dependencies
flutter pub get

# 3. Run on web
flutter run -d web

# App will open on http://localhost:5000
```

## API Keys Needed

To use the full app, you'll need:

1. **Google Gemini API Key**
   - Sign up at https://makersuite.google.com/app/apikey
   - Free tier: 60 requests/minute

2. **USDA FoodData Central API Key**
   - Sign up at https://fdc.nal.usda.gov/api-key-signup
   - Free tier: 2 requests/second

3. **Spoonacular API Key** (Optional)
   - Sign up at https://spoonacular.com/food-api
   - Free tier: 150 points/day

## Testing the API

```bash
# Register a user
curl -X POST http://localhost:8000/api/auth/register \
  -H "Content-Type: application/json" \
  -d '{
    "email": "test@example.com",
    "username": "testuser",
    "password": "password123",
    "name": "Test User"
  }'

# Login
curl -X POST http://localhost:8000/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "test@example.com",
    "password": "password123"
  }'

# Check health
curl http://localhost:8000/health
```

## Troubleshooting

**Port 8000 already in use:**
```bash
# Find process using port 8000
lsof -i :8000
# Kill it
kill -9 <PID>
```

**Can't find Flutter:**
```bash
# Add Flutter to PATH
export PATH="$PATH:/path/to/flutter/bin"
flutter doctor
```

**Database locked error:**
- Delete `nutrition_react.db`
- Restart the server

## Full Stack Running

Once both are running:
1. Backend: http://localhost:8000
2. Frontend: http://localhost:5000
3. Test by logging in and using all features
