import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/api_service.dart';
import 'user_provider.dart';

class HydrationInsights {
  final String status;
  final String message;
  final List<String> recommendations;
  final String aiAdvice;
  final String peakTime;
  final String timingAnalysis;

  const HydrationInsights({
    required this.status,
    required this.message,
    required this.recommendations,
    required this.aiAdvice,
    required this.peakTime,
    required this.timingAnalysis,
  });

  factory HydrationInsights.fromMap(Map<String, dynamic> map) {
    return HydrationInsights(
      status: map['status'] ?? 'Stable',
      message: map['message'] ?? '',
      recommendations: List<String>.from(map['recommendations'] ?? []),
      aiAdvice: map['ai_advice'] ?? '',
      peakTime: map['peak_time'] ?? '',
      timingAnalysis: map['timing_analysis'] ?? '',
    );
  }
}

// Hydration Insights State

class HydrationInsightsState {
  final HydrationInsights? insights;
  final bool isLoading;
  final String? error;

  const HydrationInsightsState({
    this.insights,
    this.isLoading = false,
    this.error,
  });

  HydrationInsightsState copyWith({
    HydrationInsights? insights,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) =>
      HydrationInsightsState(
        insights:  insights  ?? this.insights,
        isLoading: isLoading ?? this.isLoading,
        error:     clearError ? null : (error ?? this.error),
      );
}

// Hydration Insights Notifier

class HydrationInsightsNotifier extends StateNotifier<HydrationInsightsState> {
  final HealthApiService _api;

  HydrationInsightsNotifier(this._api) : super(const HydrationInsightsState());

  /// Load (or refresh) AI hydration insights from the backend.
  Future<void> loadInsights() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final data    = await _api.getHydrationAiInsights();
      final insights = HydrationInsights.fromMap(data);
      state = state.copyWith(isLoading: false, insights: insights);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  /// Alias for refresh button.
  Future<void> refresh() => loadInsights();
}

// Hydration Insights Provider
final hydrationInsightsProvider =
    StateNotifierProvider<HydrationInsightsNotifier, HydrationInsightsState>((ref) {
  final api = ref.watch(apiServiceProvider);
  return HydrationInsightsNotifier(api);
});
