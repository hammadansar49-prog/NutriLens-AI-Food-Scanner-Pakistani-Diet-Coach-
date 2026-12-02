import 'dart:async';
import 'dart:convert';
import 'dart:io';

class ApiException implements Exception {
  ApiException(this.message, {this.status, this.fields = const {}});

  final String message;
  final int? status;
  final Map<String, String> fields;
}

class HealthProfile {
  HealthProfile({
    required this.age,
    required this.gender,
    required this.heightCm,
    required this.weightKg,
    required this.healthConditions,
    required this.dietaryPreferences,
    required this.goal,
    this.dailyCalorieTarget,
  });

  factory HealthProfile.fromJson(Map<String, dynamic> j) => HealthProfile(
        age: j['age'] as num,
        gender: j['gender'] as String,
        heightCm: j['height_cm'] as num,
        weightKg: j['weight_kg'] as num,
        healthConditions: (j['health_conditions'] as List).cast<String>(),
        dietaryPreferences: j['dietary_preferences'] as String,
        goal: j['goal'] as String,
        dailyCalorieTarget: j['daily_calorie_target'] as num?,
      );

  final num? age;
  final String gender;
  final num? heightCm;
  final num? weightKg;
  final List<String> healthConditions;
  final String dietaryPreferences;
  final String goal;
  final num? dailyCalorieTarget;

  Map<String, dynamic> toJson() => {
        'age': age,
        'gender': gender,
        'height_cm': heightCm,
        'weight_kg': weightKg,
        'health_conditions': healthConditions,
        'dietary_preferences': dietaryPreferences,
        'goal': goal,
      };
}

/// Client for the NutriLens REST API. The session lives in memory only.
class Api {
  Api(this.baseUrl);

  final String baseUrl;
  String? _token;

  Future<void> register(String name, String email, String password) async {
    final r = await _json('POST', '/api/auth/register', {'name': name, 'email': email, 'password': password});
    _token = r!['token'] as String;
  }

  Future<void> login(String email, String password) async {
    final r = await _json('POST', '/api/auth/login', {'email': email, 'password': password});
    _token = r!['token'] as String;
  }

  Future<void> resetPassword(String email) async => _json('POST', '/api/auth/reset-password', {'email': email});

  Future<void> logout() async {
    try {
      await _json('POST', '/api/auth/logout');
    } on ApiException catch (e) {
      if (e.status != 401) rethrow;
    }
    _token = null;
  }

  /// Null when the user has not set up a profile yet.
  Future<HealthProfile?> profile() async {
    try {
      return HealthProfile.fromJson((await _json('GET', '/api/profile'))!);
    } on ApiException catch (e) {
      if (e.status == 404) return null;
      rethrow;
    }
  }

  Future<HealthProfile> saveProfile(HealthProfile p) async =>
      HealthProfile.fromJson((await _json('PUT', '/api/profile', p.toJson()))!);

  Future<void> uploadImage(File file) async =>
      _send('POST', '/api/images', await file.readAsBytes(), 'application/octet-stream');

  Future<Map<String, dynamic>?> _json(String method, String path, [Object? body]) =>
      _send(method, path, body == null ? null : utf8.encode(jsonEncode(body)), 'application/json');

  Future<Map<String, dynamic>?> _send(String method, String path, List<int>? body, String type) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      return await _exchange(client, method, path, body, type).timeout(const Duration(seconds: 30));
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException('The server took too long to respond. Please try again.');
    } on IOException {
      throw ApiException('Cannot reach the server. Check your internet connection and try again.');
    } on FormatException {
      throw ApiException('The server sent an unexpected response. Please try again.');
    } finally {
      client.close(force: true);
    }
  }

  Future<Map<String, dynamic>?> _exchange(
      HttpClient client, String method, String path, List<int>? body, String type) async {
    final request = await client.openUrl(method, Uri.parse('$baseUrl$path'));
    if (_token != null) request.headers.set('Authorization', 'Bearer $_token');
    if (body != null) {
      request.headers.set('Content-Type', type);
      request.contentLength = body.length;
      request.add(body);
    }
    final response = await request.close();
    final text = await utf8.decodeStream(response);
    final data = text.isEmpty ? null : jsonDecode(text) as Map<String, dynamic>;
    if (response.statusCode >= 400) {
      throw ApiException(
        data?['error'] as String? ?? 'Something went wrong. Please try again.',
        status: response.statusCode,
        fields: (data?['fields'] as Map<String, dynamic>? ?? {}).cast<String, String>(),
      );
    }
    return data;
  }
}
