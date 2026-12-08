class ApiConfig {
  // Backend API Configuration
  static const String baseUrl = 'http://localhost:8000';
  static const String wsUrl = 'ws://localhost:8000/ws';
  
  // API Endpoints
  static const String loginEndpoint = '/api/auth/login';
  static const String registerEndpoint = '/api/auth/register';
  static const String logMealEndpoint = '/api/meals/log';
  static const String logWorkoutEndpoint = '/api/workouts/log';
  static const String getDashboardEndpoint = '/api/dashboard';
  static const String chatEndpoint = '/api/chat';
  static const String analyticsEndpoint = '/api/analytics';
  
  // External API Keys (configure via environment variables)
  static const String usdaApiKey = String.fromEnvironment(
    'USDA_API_KEY',
    defaultValue: '',
  );
  
  static const String spoonacularApiKey = String.fromEnvironment(
    'SPOONACULAR_API_KEY',
    defaultValue: '',
  );
  
  static const String geminiApiKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: '',
  );
}
