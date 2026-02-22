import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/daily_log.dart';
import '../services/api_service.dart';

// Daily Log Notifier

class DailyLogNotifier extends StateNotifier<AsyncValue<DailyLog?>> {
  static const _tag = '📋 [DailyLog]';

  DailyLogNotifier() : super(const AsyncValue.data(null));

  final _api = HealthApiService();

  /// The calendar date (yyyy-MM-dd) for which state was last fetched.
  String _trackedDate = '';

  static String _today() => DateTime.now().toIso8601String().substring(0, 10);

  /// Call this whenever the app resumes (app lifecycle). If the calendar day
  /// has changed since the last fetch, the state is reset to null so every
  /// page knows a new day has started.
  void checkDate() {
    final today = _today();
    if (_trackedDate != today) {
      _trackedDate = '';
      state = const AsyncValue.data(null);
    }
  }

  /// Fetch today's log from the backend.
  Future<void> fetchToday() async {
    final today = _today();
    if (_trackedDate.isNotEmpty && _trackedDate != today) {
      state = const AsyncValue.data(null);
    }
    _trackedDate = today;
    state = const AsyncValue.loading();
    try {
      final data = await _api.getTodayLog();
      final hasLog = !data.containsKey('message');
      if (hasLog) {
        state = AsyncValue.data(DailyLog.fromJson(data));
      } else {
        state = const AsyncValue.data(null);
      }
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  /// Log sleep entry; refresh state on success.
  Future<bool> logSleep({
    required String entryMode,
    String? bedTime,
    String? wakeTime,
    double? hours,
    String source = 'manual',
  }) async {
    try {
      final res = await _api.logSleep(
        entryMode: entryMode,
        bedTime:   bedTime,
        wakeTime:  wakeTime,
        hours:     hours,
        source:    source,
      );
      await fetchToday();
      return res['status'] == 'ok';
    } catch (e) {
      return false;
    }
  }

  /// Log a hydration entry.
  Future<bool> logHydration({required int amountMl, String? estimatedTime}) async {
    try {
      final res = await _api.logHydration(amountMl: amountMl, estimatedTime: estimatedTime);
      await fetchToday();
      return res['status'] == 'ok';
    } catch (e) {
      return false;
    }
  }

  /// Log a nutrition/meal entry.
  Future<bool> logNutrition({
    required String mealType,
    required List<Map<String, dynamic>> items,
    String? estimatedTime,
  }) async {
    try {
      final res = await _api.logNutrition(
        mealType:      mealType,
        items:         items,
        estimatedTime: estimatedTime,
      );
      await fetchToday();
      return res['status'] == 'ok';
    } catch (e) {
      return false;
    }
  }
}

final dailyLogProvider = StateNotifierProvider<DailyLogNotifier, AsyncValue<DailyLog?>>((ref) {
  return DailyLogNotifier();
});
