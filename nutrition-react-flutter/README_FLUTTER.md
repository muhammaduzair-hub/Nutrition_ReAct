# Nutrition ReAct - Flutter Frontend

## Overview

This is the Flutter frontend for the Nutrition ReAct SaaS application. It provides a cross-platform UI for web and mobile platforms to interact with the ReAct nutrition AI agent.

## Project Structure

```
nutrition-react-flutter/
├── lib/
│   ├── main.dart                 # App entry point & home screen with navigation
│   ├── config/
│   │   └── api_config.dart       # API endpoints & configuration
│   ├── screens/
│   │   ├── dashboard_screen.dart # Daily summary & recommendations
│   │   ├── chat_screen.dart      # Real-time chat with AI agent
│   │   ├── logging_screen.dart   # Log meals & workouts
│   │   └── analytics_screen.dart # Weekly stats & trends
│   ├── widgets/                  # Reusable UI components
│   ├── models/                   # Data models
│   ├── services/                 # API & WebSocket services
│   └── utils/                    # Helper functions
├── test/                         # Unit & widget tests
├── pubspec.yaml                  # Dependencies & configuration
└── README_FLUTTER.md             # This file
```

## Setup Instructions

### Prerequisites

- Flutter SDK (3.0.0 or higher)
- Dart 3.0.0 or higher
- Python backend running (see root README for setup)

### Installation

1. Navigate to the Flutter project directory:
   ```bash
   cd nutrition-react-flutter
   ```

2. Get dependencies:
   ```bash
   flutter pub get
   ```

3. Create a `.env` file in the Flutter root (copy from template if available):
   ```bash
   cp .env.example .env
   ```

## Running the App

### Web

Build and run the Flutter web version:

```bash
flutter run -d chrome
```

Or build for production:

```bash
flutter build web --release
```

The web app will be available at `http://localhost:5000` or similar.

**Testing Responsive Layout:**
- Open Chrome DevTools (F12)
- Click the device toggle icon to test mobile viewport (375px width)
- Resize the window to test tablet viewport (768px width)
- Verify all tabs (Dashboard, Chat, Logging, Analytics) render correctly at all breakpoints

### Mobile (iOS)

```bash
flutter run -d iPhone
```

Or build for release:

```bash
flutter build ios --release
```

### Mobile (Android)

```bash
flutter run -d android
```

Or build for release:

```bash
flutter build apk --release
```

## Responsive Design

The app uses Flutter's responsive layout capabilities:

- **Mobile** (< 600px): Bottom navigation bar + tab content
- **Tablet/Desktop** (≥ 600px): Side navigation rail + main content area

Key responsive components:
- `NavigationRail` for larger screens
- `BottomNavigationBar` for mobile
- `MediaQuery.of(context).size.width` for breakpoint detection
- Flexible layouts with `Expanded` and `SingleChildScrollView`

## Features by Tab

### 1. Dashboard
- Daily macro summary (Calories, Protein, Carbs, Fat)
- Recent activity feed
- AI-generated recommendations based on user data

### 2. Chat
- Real-time conversation with the ReAct AI agent
- Displays reasoning steps from agent
- WebSocket connection for streaming updates
- Auto-scroll to latest message

### 3. Logging
- Toggle between meal and workout logging
- Form validation and error handling
- Instant feedback via SnackBar

### 4. Analytics
- Weekly summary statistics
- Trend visualization (chart placeholder)
- Goal progress tracking with progress bars
- Colored indicators for different metrics

## API Integration

All API calls go through `services/api_service.dart`:

- REST endpoints for CRUD operations
- WebSocket connection for real-time chat
- Automatic token refresh for auth
- Error handling & retry logic

Configuration: See `lib/config/api_config.dart`

## Testing

### Widget Tests

```bash
flutter test test/
```

### Web Build Verification

```bash
flutter build web --release
flutter pub global activate webdev
webdev serve build/web
```

### Responsive Layout Testing

```bash
flutter run -d chrome --verbose
```

Then manually test at:
- 375px (mobile)
- 768px (tablet)
- 1024px+ (desktop)

## Build & Deployment

### Web Deployment

The `flutter build web` command generates optimized code in `build/web/`:

```bash
flutter build web --release --web-renderer html
```

This can be deployed to any static hosting service:
- Firebase Hosting
- Vercel
- Netlify
- AWS S3 + CloudFront

### Mobile Deployment

**iOS:**
1. Update version in `pubspec.yaml`
2. Run: `flutter build ios --release`
3. Upload to App Store via Xcode

**Android:**
1. Set up signing key
2. Run: `flutter build appbundle --release`
3. Upload to Google Play Console

## Troubleshooting

### "Cannot connect to backend"
- Ensure the Python backend is running on `localhost:8000`
- Check firewall settings
- Verify backend URL in `lib/config/api_config.dart`

### "WebSocket connection failed"
- Confirm WebSocket is enabled in backend
- Check browser console for CORS errors
- Try refreshing the page

### "Layout issues on mobile"
- Verify screen width detection: `MediaQuery.of(context).size.width`
- Check `SingleChildScrollView` is used for overflow
- Test with actual device or emulator

## Contributing

1. Create a feature branch: `git checkout -b feature/my-feature`
2. Commit changes: `git commit -am 'Add feature'`
3. Push to branch: `git push origin feature/my-feature`
4. Create Pull Request

## Dependencies

Key packages:
- **provider**: State management
- **http**: HTTP client for REST API
- **web_socket_channel**: WebSocket client
- **intl**: Date & time formatting
- **charts_flutter**: Data visualization
- **flutter_dotenv**: Environment variables

See `pubspec.yaml` for complete list.

## Performance Tips

- Use `const` constructors where possible
- Implement `shouldRebuild()` in `ChangeNotifier`
- Lazy load screens with `IndexedStack`
- Optimize images and assets
- Monitor network usage in DevTools

## Resources

- [Flutter Documentation](https://flutter.dev/docs)
- [Flutter Responsive Design](https://flutter.dev/docs/development/ui/layout/responsive)
- [Flutter WebSocket](https://pub.dev/packages/web_socket_channel)
- [Material Design Guidelines](https://material.io/design)

## License

Proprietary - Nutrition ReAct
