import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;


// Configuration

class ApiConfig {
  /// Production backend — live on Render.
  static const String baseUrl = 'https://trivita-backend.onrender.com';

  /// Standard timeout for regular API calls.
  static const Duration timeout = Duration(seconds: 60);

  /// Extended timeout for AI/LLM endpoints (cold-start safe).
  static const Duration llmTimeout = Duration(seconds: 90);

  static const Map<String, String> headers = {
    'Content-Type': 'application/json',
    'Accept':       'application/json',
  };

  /// POST /notifications/register-token — call after FCM token is available.
  static Future<void> registerFcmToken(String uid, String fcmToken) async {
    final url = '$baseUrl/notifications/register-token';
    debugPrint('🔔 [ApiConfig] Registering FCM token: uid=$uid, token=${fcmToken.substring(0, 10)}...');
    try {
      final resp = await http
          .post(
            Uri.parse(url),
            headers: headers,
            body: jsonEncode({'uid': uid, 'fcm_token': fcmToken}),
          )
          .timeout(const Duration(seconds: 15));
      
      if (resp.statusCode == 200) {
        debugPrint('🔔 [ApiConfig] FCM token registered ✅ (Status 200)');
      } else {
        debugPrint('🔴 [ApiConfig] FCM token registration ❌ HTTP ${resp.statusCode}: ${resp.body}');
      }
    } catch (e) {
      debugPrint('🔴 [ApiConfig] registerFcmToken error: $e');
    }
  }
}


// Exceptions

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  ApiException(this.message, [this.statusCode]);
  @override
  String toString() => 'ApiException: $message (Status: $statusCode)';
}

// Service Logic

class HealthApiService {
  // UID helper
  // Only the uid string is needed — no bearer token sent to the backend.

  Future<String?> _getUid() async {
    User? user = FirebaseAuth.instance.currentUser;
    user ??= await FirebaseAuth.instance.authStateChanges().first;
    return user?.uid;
  }

  // Connectivity checks

  /// Health ping to wake up the backend.
  Future<bool> testConnection() async {
    try {
      final response = await http
          .get(
            Uri.parse('${ApiConfig.baseUrl}/health'),
            headers: ApiConfig.headers,
          )
          .timeout(ApiConfig.timeout);
      return response.statusCode == 200;
    } on SocketException {
      return false;
    } on TimeoutException {
      return false;
    } catch (_) {
      return false;
    }
  }

  // User Management

  /// POST /profile/create
  Future<Map<String, dynamic>> createUser({
    required String userId,
    required String name,
    required String email,
    required int age,
    required double weight,
    required double height,
    required String gender,
    String weightGoal = 'maintain',
    double targetWeightChangeKg = 0,
    int targetTimelineWeeks = 12,
    String activityLevel = 'moderate',
    double sleepTargetHours = 8.0,
    String sleepTime = '10:00 PM',
    String wakeTime = '6:00 AM',
    String lifestyle = 'moderate',
  }) async {
    try {
      final payload = {
        'firebase_uid':            userId,
        'email':                   email,
        'name':                    name,
        'age':                     age,
        'weight_kg':               weight,
        'height_cm':               height,
        'gender':                  gender.toLowerCase(),
        'goal':                    weightGoal,
        'activity_level':          activityLevel,
        'target_weight_change_kg': targetWeightChangeKg,
        'timeline_weeks':          targetTimelineWeeks,
        'sleep_target_hours':      sleepTargetHours,
        'sleep_time':              sleepTime,
        'wake_time':               wakeTime,
      };

      final response = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/profile/create'),
            headers: ApiConfig.headers,
            body: jsonEncode(payload),
          )
          .timeout(ApiConfig.timeout);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return {
          'status':         data['status'],
          'firebase_uid':   data['firebase_uid'],
          'name':           data['name'] ?? name,
          'email':          data['email'] ?? email,
          'age':            age,
          'gender':         gender,
          'weight_kg':      weight,
          'height_cm':      height,
          'goal':           weightGoal,
          'activity_level': activityLevel,
          'sleep_time':     sleepTime,
          'wake_time':      wakeTime,
          'targets':        data['targets'],
        };
      } else {
        final errorData = jsonDecode(response.body);
        throw ApiException(
          errorData['detail'] ?? 'Failed to create user',
          response.statusCode,
        );
      }
    } on ApiException {
      rethrow;
    } on SocketException {
      throw ApiException('No internet connection. Please check your network.');
    } on TimeoutException {
      throw ApiException(
        'Server is waking up... please wait a moment and try again.',
      );
    } catch (e) {
      throw ApiException('Network error: $e');
    }
  }

  /// Fetch user profile.
  Future<Map<String, dynamic>> getUser(String userId, {String? idToken}) async {
    try {
      final response = await http
          .get(
            Uri.parse('${ApiConfig.baseUrl}/profile/$userId'),
            headers: ApiConfig.headers,
          )
          .timeout(ApiConfig.timeout);

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      } else if (response.statusCode == 404) {
        throw ApiException('User not found', 404);
      } else {
        throw ApiException('Failed to get user', response.statusCode);
      }
    } on ApiException {
      rethrow;
    } on SocketException {
      throw ApiException('No internet connection. Please check your network.');
    } on TimeoutException {
      throw ApiException('Server is waking up... please wait a moment and try again.');
    } catch (e) {
      throw ApiException('Network error: $e');
    }
  }

  /// Update user profile.
  Future<Map<String, dynamic>> updateUser(
    String userId,
    Map<String, dynamic> updates,
  ) async {
    try {
      final response = await http
          .put(
            Uri.parse('${ApiConfig.baseUrl}/users/$userId/update'),
            headers: ApiConfig.headers,
            body: jsonEncode(updates),
          )
          .timeout(ApiConfig.timeout);

      if (response.statusCode == 200) return jsonDecode(response.body);
      throw ApiException('Failed to update user', response.statusCode);
    } on ApiException {
      rethrow;
    } on SocketException {
      throw ApiException('No internet connection.');
    } on TimeoutException {
      throw ApiException('Request timed out. Please try again.');
    } catch (e) {
      throw ApiException('Network error: $e');
    }
  }

  // Health Analysis

  Future<Map<String, dynamic>> getUserAnalysis(
    String userId, {
    String day = 'day1',
  }) async {
    try {
      final response = await http
          .get(
            Uri.parse('${ApiConfig.baseUrl}/users/$userId/analysis?day=$day'),
            headers: ApiConfig.headers,
          )
          .timeout(ApiConfig.timeout);

      if (response.statusCode == 200) return jsonDecode(response.body);
      throw ApiException('Failed to get analysis', response.statusCode);
    } on ApiException {
      rethrow;
    } on SocketException {
      throw ApiException('No internet connection.');
    } on TimeoutException {
      throw ApiException('Request timed out. Please try again.');
    } catch (e) {
      throw ApiException('Network error: $e');
    }
  }

  Future<Map<String, dynamic>> getUserAnalysisForDay(
    String userId,
    String day,
  ) async {
    if (!['day1', 'day2', 'day3', 'day4', 'day5', 'day6', 'day7']
        .contains(day)) {
      throw ApiException('Invalid day. Use day1 through day7');
    }
    try {
      final response = await http
          .get(
            Uri.parse('${ApiConfig.baseUrl}/users/$userId/analysis/$day'),
            headers: ApiConfig.headers,
          )
          .timeout(ApiConfig.timeout);

      if (response.statusCode == 200) return jsonDecode(response.body);
      throw ApiException('Failed to get analysis', response.statusCode);
    } on ApiException {
      rethrow;
    } on SocketException {
      throw ApiException('No internet connection.');
    } on TimeoutException {
      throw ApiException('Request timed out. Please try again.');
    } catch (e) {
      throw ApiException('Network error: $e');
    }
  }

  Future<Map<String, dynamic>> getDailyLogs(String day) async {
    try {
      final response = await http
          .get(
            Uri.parse('${ApiConfig.baseUrl}/daily-logs/$day'),
            headers: ApiConfig.headers,
          )
          .timeout(ApiConfig.timeout);

      if (response.statusCode == 200) return jsonDecode(response.body);
      throw ApiException('Failed to get daily logs', response.statusCode);
    } on ApiException {
      rethrow;
    } on SocketException {
      throw ApiException('No internet connection.');
    } on TimeoutException {
      throw ApiException('Request timed out. Please try again.');
    } catch (e) {
      throw ApiException('Network error: $e');
    }
  }

  // Daily Logs

  /// GET /log/today?uid=...
  Future<Map<String, dynamic>> getTodayLog() async {
    final uid = await _getUid();
    if (uid == null) throw ApiException('Not signed in', 401);
    try {
      final resp = await http
          .get(
            Uri.parse('${ApiConfig.baseUrl}/log/today?uid=$uid'),
            headers: ApiConfig.headers,
          )
          .timeout(ApiConfig.timeout);
      if (resp.statusCode == 200) return jsonDecode(resp.body);
      throw ApiException('Failed to fetch today log', resp.statusCode);
    } on ApiException {
      rethrow;
    } on SocketException {
      throw ApiException('No internet connection.');
    } on TimeoutException {
      throw ApiException('Server is waking up... please wait a moment and try again.');
    } catch (e) {
      throw ApiException('Network error: $e');
    }
  }

  /// GET /log/{date}?uid=...
  Future<Map<String, dynamic>> getLogByDate(String date) async {
    final uid = await _getUid();
    if (uid == null) throw ApiException('Not signed in', 401);
    try {
      final resp = await http
          .get(
            Uri.parse('${ApiConfig.baseUrl}/log/$date?uid=$uid'),
            headers: ApiConfig.headers,
          )
          .timeout(ApiConfig.timeout);
      if (resp.statusCode == 200) return jsonDecode(resp.body);
      throw ApiException('Failed to fetch log for $date', resp.statusCode);
    } on ApiException {
      rethrow;
    } on SocketException {
      throw ApiException('No internet connection.');
    } on TimeoutException {
      throw ApiException('Request timed out. Please try again.');
    } catch (e) {
      throw ApiException('Network error: $e');
    }
  }

  /// POST /log/sleep?uid=...
  Future<Map<String, dynamic>> logSleep({
    required String entryMode,
    String? bedTime,
    String? wakeTime,
    double? hours,
    String source = 'manual',
  }) async {
    final uid = await _getUid();
    if (uid == null) throw ApiException('Not signed in', 401);
    try {
      final body = <String, dynamic>{
        'entry_mode': entryMode,
        'source':     source,
        'bed_time':   bedTime,
        'wake_time':  wakeTime,
        'hours':      hours,
      }..removeWhere((_, v) => v == null);
      final resp = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/log/sleep?uid=$uid'),
            headers: ApiConfig.headers,
            body: jsonEncode(body),
          )
          .timeout(ApiConfig.timeout);
      if (resp.statusCode == 200 || resp.statusCode == 201) {
        return jsonDecode(resp.body);
      }
      final err = jsonDecode(resp.body);
      throw ApiException(err['detail'] ?? 'Failed to log sleep', resp.statusCode);
    } on ApiException {
      rethrow;
    } on SocketException {
      throw ApiException('No internet connection.');
    } on TimeoutException {
      throw ApiException('Server is waking up... please wait a moment and try again.');
    } catch (e) {
      throw ApiException('Network error: $e');
    }
  }

  /// POST /log/hydration?uid=...
  Future<Map<String, dynamic>> logHydration({
    required int amountMl,
    String? estimatedTime,
  }) async {
    final uid = await _getUid();
    if (uid == null) throw ApiException('Not signed in', 401);
    try {
      final body = <String, dynamic>{
        'amount_ml':      amountMl,
        'estimated_time': estimatedTime,
      }..removeWhere((_, v) => v == null);
      final resp = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/log/hydration?uid=$uid'),
            headers: ApiConfig.headers,
            body: jsonEncode(body),
          )
          .timeout(ApiConfig.timeout);
      if (resp.statusCode == 200 || resp.statusCode == 201) {
        return jsonDecode(resp.body);
      }
      final err = jsonDecode(resp.body);
      throw ApiException(
        err['detail'] ?? 'Failed to log hydration',
        resp.statusCode,
      );
    } on ApiException {
      rethrow;
    } on SocketException {
      throw ApiException('No internet connection.');
    } on TimeoutException {
      throw ApiException('Server is waking up... please wait a moment and try again.');
    } catch (e) {
      throw ApiException('Network error: $e');
    }
  }

  /// Generate or fetch today's meal plan.
  Future<Map<String, dynamic>> getMealPlan() async {
    final uid = await _getUid();
    if (uid == null) throw ApiException('Not signed in', 401);
    try {
      final resp = await http
          .get(
            Uri.parse('${ApiConfig.baseUrl}/meal-plan?uid=$uid'),
            headers: ApiConfig.headers,
          )
          .timeout(ApiConfig.llmTimeout);
      if (resp.statusCode == 200) return jsonDecode(resp.body);
      throw ApiException('Failed to fetch meal plan', resp.statusCode);
    } on ApiException {
      rethrow;
    } on SocketException {
      throw ApiException('No internet connection.');
    } on TimeoutException {
      throw ApiException('Server is waking up... please wait a moment and try again.');
    } catch (e) {
      throw ApiException('Network error: $e');
    }
  }

  /// GET /meal-plan/saved?uid=&date=YYYY-MM-DD
  Future<Map<String, dynamic>> getSavedMealPlan(String date) async {
    final uid = await _getUid();
    if (uid == null) throw ApiException('Not signed in', 401);
    try {
      final resp = await http
          .get(
            Uri.parse(
                '${ApiConfig.baseUrl}/meal-plan/saved?uid=$uid&date=$date'),
            headers: ApiConfig.headers,
          )
          .timeout(ApiConfig.timeout);
      if (resp.statusCode == 200) return jsonDecode(resp.body);
      throw ApiException('Failed to fetch saved meal plan', resp.statusCode);
    } on ApiException {
      rethrow;
    } on SocketException {
      throw ApiException('No internet connection.');
    } on TimeoutException {
      throw ApiException('Server is waking up... please wait a moment and try again.');
    } catch (e) {
      throw ApiException('Network error: $e');
    }
  }

  /// POST /meal-plan/generate — AI generate full-day plan without saving
  Future<Map<String, dynamic>> generateAiMealPlan(String cuisineType) async {
    final uid = await _getUid();
    if (uid == null) throw ApiException('Not signed in', 401);
    try {
      final resp = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/meal-plan/generate'),
            headers: ApiConfig.headers,
            body: jsonEncode({'uid': uid, 'cuisine_type': cuisineType}),
          )
          .timeout(ApiConfig.llmTimeout);
      if (resp.statusCode == 200) return jsonDecode(resp.body);
      throw ApiException('Failed to generate AI meal plan', resp.statusCode);
    } on ApiException {
      rethrow;
    } on SocketException {
      throw ApiException('No internet connection.');
    } on TimeoutException {
      throw ApiException('Server is waking up... please wait a moment and try again.');
    } catch (e) {
      throw ApiException('Network error: $e');
    }
  }

  /// POST /meal-plan/save — upsert a plan into meal_plans collection
  Future<Map<String, dynamic>> saveMealPlan(
      Map<String, dynamic> data) async {
    final uid = await _getUid();
    if (uid == null) throw ApiException('Not signed in', 401);
    try {
      final payload = {'uid': uid, ...data};
      final resp = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/meal-plan/save'),
            headers: ApiConfig.headers,
            body: jsonEncode(payload),
          )
          .timeout(ApiConfig.timeout);
      if (resp.statusCode == 200) return jsonDecode(resp.body);
      final err = jsonDecode(resp.body);
      throw ApiException(
        err['detail'] ?? 'Failed to save meal plan',
        resp.statusCode,
      );
    } on ApiException {
      rethrow;
    } on SocketException {
      throw ApiException('No internet connection.');
    } on TimeoutException {
      throw ApiException('Request timed out. Please try again.');
    } catch (e) {
      throw ApiException('Network error: $e');
    }
  }

  /// POST /log/nutrition?uid=...
  Future<Map<String, dynamic>> logNutrition({
    required String mealType,
    required List<Map<String, dynamic>> items,
    String? estimatedTime,
  }) async {
    final uid = await _getUid();
    if (uid == null) throw ApiException('Not signed in', 401);
    try {
      final body = <String, dynamic>{
        'meal_type':      mealType,
        'items':          items,
        'estimated_time': estimatedTime,
      }..removeWhere((_, v) => v == null);
      final resp = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/log/nutrition?uid=$uid'),
            headers: ApiConfig.headers,
            body: jsonEncode(body),
          )
          .timeout(ApiConfig.timeout);
      if (resp.statusCode == 200 || resp.statusCode == 201) {
        return jsonDecode(resp.body);
      }
      final err = jsonDecode(resp.body);
      throw ApiException(
        err['detail'] ?? 'Failed to log nutrition',
        resp.statusCode,
      );
    } on ApiException {
      rethrow;
    } on SocketException {
      throw ApiException('No internet connection.');
    } on TimeoutException {
      throw ApiException('Server is waking up... please wait a moment and try again.');
    } catch (e) {
      throw ApiException('Network error: $e');
    }
  }

  /// GET /analytics/weekly?uid=...&week=1-4
  Future<Map<String, dynamic>> getWeeklyAnalytics(int week) async {
    final uid = await _getUid();
    if (uid == null) throw ApiException('Not signed in', 401);
    try {
      final resp = await http
          .get(
            Uri.parse(
                '${ApiConfig.baseUrl}/analytics/weekly?uid=$uid&week=$week'),
            headers: ApiConfig.headers,
          )
          .timeout(ApiConfig.timeout);
      if (resp.statusCode == 200) return jsonDecode(resp.body);
      final err = jsonDecode(resp.body);
      throw ApiException(
        err['detail'] ?? 'Failed to fetch analytics',
        resp.statusCode,
      );
    } on ApiException {
      rethrow;
    } on SocketException {
      throw ApiException('No internet connection.');
    } on TimeoutException {
      throw ApiException('Server is waking up... please wait a moment and try again.');
    } catch (e) {
      throw ApiException('Network error: $e');
    }
  }

  // AI Chatbot

  /// POST /chatbot/chat — send a message and get AI response
  Future<Map<String, dynamic>> sendChatMessage(String message) async {
    final uid = await _getUid();
    if (uid == null) throw ApiException('Not signed in', 401);
    try {
      final resp = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/chatbot/chat'),
            headers: ApiConfig.headers,
            body: jsonEncode({'message': message, 'firebase_uid': uid}),
          )
          .timeout(ApiConfig.llmTimeout);
      if (resp.statusCode == 200) return jsonDecode(resp.body);
      final err = jsonDecode(resp.body);
      throw ApiException(err['detail'] ?? 'Chat failed', resp.statusCode);
    } on ApiException {
      rethrow;
    } on SocketException {
      throw ApiException('No internet connection.');
    } on TimeoutException {
      throw ApiException('Server is waking up... please wait a moment and try again.');
    } catch (e) {
      throw ApiException('Network error: $e');
    }
  }

  /// GET /chatbot/greeting/{uid}
  Future<Map<String, dynamic>> getChatGreeting() async {
    final uid = await _getUid();
    if (uid == null) throw ApiException('Not signed in', 401);
    try {
      final resp = await http
          .get(
            Uri.parse('${ApiConfig.baseUrl}/chatbot/greeting/$uid'),
            headers: ApiConfig.headers,
          )
          .timeout(ApiConfig.timeout);
      if (resp.statusCode == 200) return jsonDecode(resp.body);
      final err = jsonDecode(resp.body);
      throw ApiException(err['detail'] ?? 'Greeting failed', resp.statusCode);
    } on ApiException {
      rethrow;
    } on SocketException {
      throw ApiException('No internet connection.');
    } on TimeoutException {
      throw ApiException('Server is waking up... please wait a moment and try again.');
    } catch (e) {
      throw ApiException('Network error: $e');
    }
  }

  /// DELETE /chatbot/history/{uid}
  Future<void> clearChatHistory() async {
    final uid = await _getUid();
    if (uid == null) throw ApiException('Not signed in', 401);
    try {
      final resp = await http
          .delete(
            Uri.parse('${ApiConfig.baseUrl}/chatbot/history/$uid'),
            headers: ApiConfig.headers,
          )
          .timeout(ApiConfig.timeout);
      if (resp.statusCode != 200) {
        final err = jsonDecode(resp.body);
        throw ApiException(err['detail'] ?? 'Clear failed', resp.statusCode);
      }
    } on ApiException {
      rethrow;
    } on SocketException {
      throw ApiException('No internet connection.');
    } on TimeoutException {
      throw ApiException('Request timed out. Please try again.');
    } catch (e) {
      throw ApiException('Network error: $e');
    }
  }

  /// POST /chatbot/quick-ask/{uid}?question_type=...
  Future<Map<String, dynamic>> quickAsk(String questionType) async {
    final uid = await _getUid();
    if (uid == null) throw ApiException('Not signed in', 401);
    try {
      final resp = await http
          .post(
            Uri.parse(
              '${ApiConfig.baseUrl}/chatbot/quick-ask/$uid?question_type=$questionType',
            ),
            headers: ApiConfig.headers,
          )
          .timeout(ApiConfig.llmTimeout);
      if (resp.statusCode == 200) return jsonDecode(resp.body);
      final err = jsonDecode(resp.body);
      throw ApiException(err['detail'] ?? 'Quick ask failed', resp.statusCode);
    } on ApiException {
      rethrow;
    } on SocketException {
      throw ApiException('No internet connection.');
    } on TimeoutException {
      throw ApiException('Server is waking up... please wait a moment and try again.');
    } catch (e) {
      throw ApiException('Network error: $e');
    }
  }

  // Sleep AI Insights

  /// GET /sleep/ai-insights?uid=
  Future<Map<String, dynamic>> getSleepAiInsights() async {
    final uid = await _getUid();
    if (uid == null) throw ApiException('Not signed in', 401);
    try {
      final resp = await http
          .get(
            Uri.parse('${ApiConfig.baseUrl}/sleep/ai-insights?uid=$uid'),
            headers: ApiConfig.headers,
          )
          .timeout(ApiConfig.llmTimeout);
      if (resp.statusCode == 200) return jsonDecode(resp.body);
      final err = jsonDecode(resp.body);
      throw ApiException(
        err['detail'] ?? 'Sleep insights failed',
        resp.statusCode,
      );
    } on ApiException {
      rethrow;
    } on SocketException {
      throw ApiException('No internet connection.');
    } on TimeoutException {
      throw ApiException('Server is waking up... please wait a moment and try again.');
    } catch (e) {
      throw ApiException('Network error: $e');
    }
  }

  // Predictive Analysis

  /// GET /predictive/analysis?uid=
  Future<Map<String, dynamic>> getPredictiveAnalysis() async {
    final uid = await _getUid();
    if (uid == null) throw ApiException('Not signed in', 401);
    try {
      final resp = await http
          .get(
            Uri.parse('${ApiConfig.baseUrl}/predictive/analysis?uid=$uid'),
            headers: ApiConfig.headers,
          )
          .timeout(ApiConfig.llmTimeout);
      if (resp.statusCode == 200) return jsonDecode(resp.body);
      final err = jsonDecode(resp.body);
      throw ApiException(
        err['detail'] ?? 'Predictive analysis failed',
        resp.statusCode,
      );
    } on ApiException {
      rethrow;
    } on SocketException {
      throw ApiException('No internet connection.');
    } on TimeoutException {
      throw ApiException('Server is waking up... please wait a moment and try again.');
    } catch (e) {
      throw ApiException('Network error: $e');
    }
  }

  // Hydration AI Insights

  /// GET /hydration/ai-insights?uid=
  Future<Map<String, dynamic>> getHydrationAiInsights() async {
    final uid = await _getUid();
    if (uid == null) throw ApiException('Not signed in', 401);
    try {
      final resp = await http
          .get(
            Uri.parse('${ApiConfig.baseUrl}/hydration/ai-insights?uid=$uid'),
            headers: ApiConfig.headers,
          )
          .timeout(ApiConfig.llmTimeout);
      if (resp.statusCode == 200) return jsonDecode(resp.body);
      final err = jsonDecode(resp.body);
      throw ApiException(
        err['detail'] ?? 'Hydration insights failed',
        resp.statusCode,
      );
    } on ApiException {
      rethrow;
    } on SocketException {
      throw ApiException('No internet connection.');
    } on TimeoutException {
      throw ApiException('Server is waking up... please wait a moment and try again.');
    } catch (e) {
      throw ApiException('Network error: $e');
    }
  }

  // Notifications

  /// POST /notifications/register-token — call on every app open.
  Future<void> registerFcmToken(String fcmToken) async {
    final uid = await _getUid();
    if (uid == null) return;
    try {
      await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/notifications/register-token'),
            headers: ApiConfig.headers,
            body: jsonEncode({'uid': uid, 'fcm_token': fcmToken}),
          )
          .timeout(ApiConfig.timeout);
    } catch (_) {
      // Best-effort — swallow silently so app startup isn't blocked.
    }
  }

  /// GET /notifications/preferences?uid=
  Future<Map<String, dynamic>> getNotificationPrefs() async {
    final uid = await _getUid();
    if (uid == null) throw ApiException('Not signed in', 401);
    try {
      final resp = await http
          .get(
            Uri.parse(
                '${ApiConfig.baseUrl}/notifications/preferences?uid=$uid'),
            headers: ApiConfig.headers,
          )
          .timeout(ApiConfig.timeout);
      if (resp.statusCode == 200) return jsonDecode(resp.body);
      throw ApiException('Failed to fetch notification prefs', resp.statusCode);
    } on ApiException {
      rethrow;
    } on SocketException {
      throw ApiException('No internet connection.');
    } on TimeoutException {
      throw ApiException('Request timed out.');
    } catch (e) {
      throw ApiException('Network error: $e');
    }
  }

  /// POST /notifications/preferences
  Future<void> saveNotificationPrefs(Map<String, dynamic> prefs) async {
    final uid = await _getUid();
    if (uid == null) throw ApiException('Not signed in', 401);
    try {
      final payload = {'uid': uid, ...prefs};
      final resp = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/notifications/preferences'),
            headers: ApiConfig.headers,
            body: jsonEncode(payload),
          )
          .timeout(ApiConfig.timeout);
      if (resp.statusCode != 200) {
        throw ApiException('Failed to save notification prefs', resp.statusCode);
      }
    } on ApiException {
      rethrow;
    } on SocketException {
      throw ApiException('No internet connection.');
    } on TimeoutException {
      throw ApiException('Request timed out.');
    } catch (e) {
      throw ApiException('Network error: $e');
    }
  }

  /// GET /notifications/status?uid= — live status of today's 16 slots.
  Future<Map<String, dynamic>> getNotificationStatus() async {
    final uid = await _getUid();
    if (uid == null) throw ApiException('Not signed in', 401);
    try {
      final resp = await http
          .get(
            Uri.parse('${ApiConfig.baseUrl}/notifications/status?uid=$uid'),
            headers: ApiConfig.headers,
          )
          .timeout(ApiConfig.timeout);
      if (resp.statusCode == 200) return jsonDecode(resp.body);
      throw ApiException('Failed to fetch notification status', resp.statusCode);
    } on ApiException {
      rethrow;
    } on SocketException {
      throw ApiException('No internet connection.');
    } on TimeoutException {
      throw ApiException('Request timed out.');
    } catch (e) {
      throw ApiException('Network error: $e');
    }
  }

  /// Log action from notification.
  Future<Map<String, dynamic>> quickLogFromNotification({
    required String notificationType,
    required String slotLabel,
    required String action,
    String? date,
  }) async {
    final uid = await _getUid();
    if (uid == null) throw ApiException('Not signed in', 401);
    try {
      final body = <String, dynamic>{
        'uid':               uid,
        'notification_type': notificationType,
        'slot_label':        slotLabel,
        'action':            action,
        if (date != null) 'date': date,
      };
      final resp = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/notifications/quick-log'),
            headers: ApiConfig.headers,
            body: jsonEncode(body),
          )
          .timeout(ApiConfig.timeout);
      if (resp.statusCode == 200) return jsonDecode(resp.body);
      throw ApiException('Quick-log failed', resp.statusCode);
    } on ApiException {
      rethrow;
    } on SocketException {
      throw ApiException('No internet connection.');
    } on TimeoutException {
      throw ApiException('Request timed out.');
    } catch (e) {
      throw ApiException('Network error: $e');
    }
  }

  /// Acknowledge notification.
  Future<void> ackNotification({
    required String notificationType,
    required String slotLabel,
    String? date,
  }) async {
    final uid = await _getUid();
    if (uid == null) return;
    try {
      await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/notifications/ack'),
            headers: ApiConfig.headers,
            body: jsonEncode({
              'uid':               uid,
              'notification_type': notificationType,
              'slot_label':        slotLabel,
              if (date != null) 'date': date,
            }),
          )
          .timeout(ApiConfig.timeout);
    } catch (_) {
      // best-effort
    }
  }

  /// Static helper used from background/foreground notification action handlers
  /// where we don't have access to a WidgetRef or BuildContext.
  static Future<void> quickLogBackground({
    required String uid,
    required String notificationType,
    required String slotLabel,
    required String action,
    String? date,
  }) async {
    final url = '${ApiConfig.baseUrl}/notifications/quick-log';
    debugPrint('🔔 [API BG] POST $url  uid=$uid  type=$notificationType  slot=$slotLabel  action=$action');
    try {
      final resp = await http
          .post(
            Uri.parse(url),
            headers: ApiConfig.headers,
            body: jsonEncode({
              'uid':               uid,
              'notification_type': notificationType,
              'slot_label':        slotLabel,
              'action':            action,
              if (date != null) 'date': date,
            }),
          )
          .timeout(const Duration(seconds: 60)); // Long timeout for Render wake-up
      if (resp.statusCode == 200) {
        debugPrint('🔔 [API BG] quick-log ✅ ${resp.statusCode}: ${resp.body}');
      } else {
        debugPrint('🔔 [API BG] quick-log ❌ HTTP ${resp.statusCode}: ${resp.body}');
      }
    } catch (e) {
      debugPrint('🔔 [API BG] quickLogBackground error: $e');
      if (e.toString().contains('TimeoutException')) {
        debugPrint('🔔 [API BG] ⚠️ Request timed out — Render backend may be cold-starting.');
      }
    }
  }
}
