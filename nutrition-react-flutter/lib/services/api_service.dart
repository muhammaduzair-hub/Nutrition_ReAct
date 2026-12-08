import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../config/api_config.dart';

/// Failed API call. [message] is safe to show to the user.
class ApiException implements Exception {
  final int statusCode;
  final String message;

  ApiException(this.statusCode, this.message);

  @override
  String toString() => message;
}

class ApiService {
  static final ApiService _instance = ApiService._internal();

  factory ApiService() {
    return _instance;
  }

  ApiService._internal();

  // A server that accepts the connection but never answers must not hang the UI.
  static const _timeout = Duration(seconds: 15);

  String? _token;

  /// True while a user is signed in. The app root listens to swap login / tabs.
  final ValueNotifier<bool> loggedIn = ValueNotifier(false);

  ApiException _error(http.Response response) {
    String? detail;
    try {
      final body = jsonDecode(response.body);
      if (body is Map && body['detail'] is String) detail = body['detail'];
    } catch (_) {
      // Non-JSON body: fall through to the generic message.
    }
    return ApiException(
      response.statusCode,
      detail ?? 'Request failed (${response.statusCode})',
    );
  }

  Future<void> login(String email, String password) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}${ApiConfig.loginEndpoint}'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email,
        'password': password,
      }),
    ).timeout(_timeout);

    if (response.statusCode != 200) throw _error(response);
    _token = jsonDecode(response.body)['access_token'];
    loggedIn.value = true;
  }

  Future<void> register({
    required String username,
    required String email,
    required String password,
    required String name,
  }) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}${ApiConfig.registerEndpoint}'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'username': username,
        'email': email,
        'password': password,
        'name': name,
      }),
    ).timeout(_timeout);

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw _error(response);
    }
  }

  void logout() {
    _token = null;
    loggedIn.value = false;
  }

  Future<Map<String, dynamic>> logMeal(
    String foodName,
    int quantityGrams,
  ) async {
    if (_token == null) throw Exception('Not authenticated');

    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}${ApiConfig.logMealEndpoint}'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_token',
      },
      body: jsonEncode({
        'food_name': foodName,
        'quantity_grams': quantityGrams,
      }),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to log meal: ${response.statusCode}');
    }
  }

  Future<Map<String, dynamic>> logWorkout(
    String exerciseType,
    int durationMinutes,
    String intensity,
  ) async {
    if (_token == null) throw Exception('Not authenticated');

    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}${ApiConfig.logWorkoutEndpoint}'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_token',
      },
      body: jsonEncode({
        'exercise_type': exerciseType,
        'duration_minutes': durationMinutes,
        'intensity': intensity,
      }),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to log workout: ${response.statusCode}');
    }
  }

  /// Asks the AI coach. Returns the reply text; throws [ApiException] with a
  /// message that is safe to show (e.g. 503 "AI is not configured...").
  Future<String> sendChat(String message) async {
    if (_token == null) throw ApiException(401, 'Not authenticated');

    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}${ApiConfig.chatEndpoint}'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_token',
      },
      body: jsonEncode({'content': message}),
    ).timeout(_timeout);

    if (response.statusCode == 422) {
      // FastAPI sends validation errors as a list, which _error cannot show.
      throw ApiException(
          422, 'Your message is empty or too long. Shorten it and try again.');
    }
    if (response.statusCode != 200) throw _error(response);
    Object? body;
    try {
      body = jsonDecode(response.body);
    } catch (_) {
      // Non-JSON body: handled with the missing-content case below.
    }
    if (body is Map && body['content'] is String) return body['content'];
    throw ApiException(
        502, 'The AI service sent an unexpected reply. Try again.');
  }

  Future<Map<String, dynamic>> getDashboard() async {
    if (_token == null) throw ApiException(401, 'Not authenticated');

    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}${ApiConfig.getDashboardEndpoint}'),
      headers: {
        'Authorization': 'Bearer $_token',
      },
    ).timeout(_timeout);

    if (response.statusCode != 200) throw _error(response);
    return jsonDecode(response.body) as Map<String, dynamic>;
  }
}
