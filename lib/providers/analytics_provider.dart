import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/api_service.dart';
import '../features/progress/analytics_data.dart';

// Analytics State

class AnalyticsState {
  final int selectedWeek;                // 1-4
  final Map<int, AnalyticsData> cache;   // week → data (to avoid re-fetching)
  final bool loading;
  final String? error;

  const AnalyticsState({
    required this.selectedWeek,
    this.cache   = const {},
    this.loading = false,
    this.error,
  });

  AnalyticsState copyWith({
    int? selectedWeek,
    Map<int, AnalyticsData>? cache,
    bool? loading,
    String? error,
    bool clearError = false,
  }) =>
      AnalyticsState(
        selectedWeek: selectedWeek ?? this.selectedWeek,
        cache:        cache        ?? this.cache,
        loading:      loading      ?? this.loading,
        error:        clearError ? null : (error ?? this.error),
      );

  AnalyticsData? get current => cache[selectedWeek];
}

// Analytics Notifier

class AnalyticsNotifier extends StateNotifier<AnalyticsState> {
  final HealthApiService _api;

  AnalyticsNotifier(this._api)
      : super(AnalyticsState(selectedWeek: _currentWeekOfMonth())) {
    selectWeek(state.selectedWeek);
  }

  /// Week 1 = days 1-7, Week 2 = 8-14, Week 3 = 15-21, Week 4 = 22-end.
  static int _currentWeekOfMonth() =>
      ((DateTime.now().day - 1) ~/ 7).clamp(0, 3) + 1;

  /// Select a week; fetches from API if not yet cached.
  Future<void> selectWeek(int week) async {
    if (state.cache.containsKey(week)) {
      state = state.copyWith(selectedWeek: week, clearError: true);
      return;
    }
    state = state.copyWith(selectedWeek: week, loading: true, clearError: true);
    try {
      final json = await _api.getWeeklyAnalytics(week);
      final data = AnalyticsData.fromJson(json);
      state = state.copyWith(
        loading: false,
        cache: {...state.cache, week: data},
      );
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
    }
  }

  /// Force-refresh current week (ignores cache).
  Future<void> refresh() async {
    final week = state.selectedWeek;
    final newCache = Map<int, AnalyticsData>.from(state.cache)..remove(week);
    state = state.copyWith(cache: newCache);
    await selectWeek(week);
  }
}

// Analytics Provider
final analyticsProvider = StateNotifierProvider<AnalyticsNotifier, AnalyticsState>(
  (ref) => AnalyticsNotifier(HealthApiService()),
);
