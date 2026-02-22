import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user_profile.dart';
import '../services/api_service.dart';

final apiServiceProvider = Provider<HealthApiService>((ref) => HealthApiService());

final userProfileProvider = StateNotifierProvider<UserProfileNotifier, UserProfile?>((ref) {
  final apiService = ref.watch(apiServiceProvider);
  return UserProfileNotifier(apiService);
});

class UserProfileNotifier extends StateNotifier<UserProfile?> {
  static const _tag = '👤 [UserProvider]';

  final HealthApiService _apiService;

  UserProfileNotifier(this._apiService) : super(null);

  Future<bool> createUser({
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
      final response = await _apiService.createUser(
        userId: userId,
        name: name,
        email: email,
        age: age,
        weight: weight,
        height: height,
        gender: gender,
        weightGoal: weightGoal,
        targetWeightChangeKg: targetWeightChangeKg,
        targetTimelineWeeks: targetTimelineWeeks,
        activityLevel: activityLevel,
        sleepTargetHours: sleepTargetHours,
        sleepTime: sleepTime,
        wakeTime: wakeTime,
        lifestyle: lifestyle,
      );

      if (response['status'] == 'created' || response['status'] == 'exists') {
        state = UserProfile.fromJson(response);
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  /// Load user profile from backend.
  Future<bool> loadUser(String userId, {String? idToken}) async {
    try {
      final userData = await _apiService.getUser(userId, idToken: idToken);
      state = UserProfile.fromJson(userData);
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Update user profile.
  Future<bool> updateUser(Map<String, dynamic> updates) async {
    if (state == null) return false;
    try {
      final response = await _apiService.updateUser(state!.id, updates);
      if (response['status'] == 'success') {
        state = UserProfile.fromJson(response['user']);
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  /// Set user profile directly (for initial setup).
  void setUser(UserProfile profile) => state = profile;

  void clearUser() => state = null;
}

// Legacy provider for compatibility
final userProvider = StateProvider<UserProfile?>((ref) {
  return ref.watch(userProfileProvider);
});

