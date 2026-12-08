# Getting Started with Nutrition ReAct

Quick start guide for developers and users.

## For Users

### Try the Web App (Easiest)

1. Ensure the backend is running (see Backend section)
2. Run Flutter web:
   ```bash
   cd nutrition-react-flutter
   flutter run -d chrome
   ```
3. Open your browser to `http://localhost:5000`
4. Test the responsive layout by resizing or using Chrome DevTools (F12)

### Test on Mobile

**iOS:**
```bash
cd nutrition-react-flutter
flutter run -d iPhone
```

**Android:**
```bash
cd nutrition-react-flutter
flutter run -d android
```

---

## For Developers

### Quick Setup (5 minutes)

#### 1. Backend (Python/FastAPI)

```bash
# Navigate to backend
cd nutrition-react-backend

# Create virtual environment
python3 -m venv venv
source venv/bin/activate

# Install dependencies
pip install -r requirements.txt

# Configure environment
cp .env.example .env

# Run server
python main.py
```

Backend runs on: `http://localhost:8000`  
API Docs: `http://localhost:8000/docs`

#### 2. Frontend (Flutter)

```bash
# Navigate to frontend
cd nutrition-react-flutter

# Get dependencies
flutter pub get

# Configure environment (optional)
cp .env.example .env

# Run web
flutter run -d chrome
```

Frontend runs on: `http://localhost:5000`

---

## Responsive Layout Testing

### In Chrome DevTools

1. Open DevTools (F12)
2. Click the device toggle icon (top-left)
3. Test these viewports:
   - **Mobile (375px)**: iPhone X
   - **Tablet (768px)**: iPad
   - **Desktop (1024px+)**: Full width

### Expected Behavior

| Viewport | Navigation | Layout |
|----------|-----------|--------|
| Mobile (<600px) | BottomNavigationBar | Full width, single column |
| Tablet (600px-1024px) | NavigationRail (left) | Sidebar + content area |
| Desktop (>1024px) | NavigationRail (left) | Sidebar + content area |

### Testing All Tabs

1. **Dashboard**: Verify cards are properly sized at all breakpoints
2. **Chat**: Ensure message bubbles don't overflow
3. **Logging**: Check form layout on small screens
4. **Analytics**: Verify charts/progress bars render correctly

---

## Demo Data

The app comes with mock data for testing:

- **Dashboard**: Shows sample macros and recommendations
- **Chat**: Can send messages (displays mock AI responses)
- **Logging**: Can log meals and workouts (shows success message)
- **Analytics**: Shows sample weekly stats and trends

No API backend required for basic testing.

---

## Common Issues & Solutions

### "Cannot connect to backend"
```bash
# Ensure backend is running
cd nutrition-react-backend
python main.py

# Check port 8000 is accessible
curl http://localhost:8000/health
```

### "Flutter command not found"
```bash
# Add Flutter to PATH
export PATH="$PATH:/path/to/flutter/bin"

# Verify installation
flutter doctor
```

### "Port already in use"
```bash
# Find process on port 8000
lsof -i :8000

# Kill process
kill -9 <PID>

# Or use different port
python main.py --port 8001
```

---

## Next Steps

1. **API Integration**: Connect frontend to real backend endpoints
2. **Authentication**: Implement login/registration UI
3. **ReAct Agent**: Build the AI reasoning loop
4. **External APIs**: Integrate USDA and Spoonacular APIs
5. **WebSocket**: Implement real-time chat streaming

---

## Useful Commands

### Backend
```bash
# Run with debug logging
python main.py --debug

# Initialize database
python main.py --init-db

# Run tests
pytest tests/

# Access API docs
# Navigate to http://localhost:8000/docs
```

### Frontend
```bash
# Clean build
flutter clean
flutter pub get

# Run with verbose logging
flutter run -d chrome --verbose

# Build for production
flutter build web --release

# Check responsive layout
flutter run -d chrome --verbose
```

---

## Resources

- **Flutter Docs**: https://flutter.dev/docs
- **FastAPI Docs**: https://fastapi.tiangolo.com/
- **Material Design**: https://material.io/design
- **ReAct Paper**: https://arxiv.org/abs/2210.03629

---

## Support

For issues or questions:
1. Check the [Main README](README.md) for detailed docs
2. Check the [Flutter README](nutrition-react-flutter/README_FLUTTER.md)
3. Review API docs at `http://localhost:8000/docs`

---

**Last Updated:** December 8, 2026
