import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/api_service.dart';
import 'user_provider.dart';

class SleepInsights {
  final String quality;
  final String message;
  final List<String> recommendations;
  final String aiAdvice;
  final String rootCause;
  final String trendAnalysis;
  final List<String> tips;

  const SleepInsights({
    required this.quality,
    required this.message,
    required this.recommendations,
    required this.aiAdvice,
    required this.rootCause,
    required this.trendAnalysis,
    required this.tips,
  });

  factory SleepInsights.fromMap(Map<String, dynamic> map) {
    return SleepInsights(
      quality: map['quality'] ?? 'Good',
      message: map['message'] ?? '',
      recommendations: List<String>.from(map['recommendations'] ?? []),
      aiAdvice: map['ai_advice'] ?? '',
      rootCause: map['root_cause'] ?? '',
      trendAnalysis: map['trend_analysis'] ?? '',
      tips: List<String>.from(map['tips'] ?? []),
    );
  }
}

// Sleep Insights State

class SleepInsightsState {
  final SleepInsights? insights;
  final bool isLoading;
  final String? error;

  const SleepInsightsState({
    this.insights,
    this.isLoading = false,
    this.error,
  });

  SleepInsightsState copyWith({
    SleepInsights? insights,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) =>
      SleepInsightsState(
        insights:  insights  ?? this.insights,
        isLoading: isLoading ?? this.isLoading,
        error:     clearError ? null : (error ?? this.error),
      );
}

// Sleep Insights Notifier

class SleepInsightsNotifier extends StateNotifier<SleepInsightsState> {
  final HealthApiService _api;

  SleepInsightsNotifier(this._api) : super(const SleepInsightsState());

  /// Load (or refresh) AI sleep insights from the backend.
  Future<void> loadInsights() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final data    = await _api.getSleepAiInsights();
      final insights = SleepInsights.fromMap(data);
      state = state.copyWith(isLoading: false, insights: insights);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  /// Alias for refresh button.
  Future<void> refresh() => loadInsights();
}

// Sleep Insights Provider
final sleepInsightsProvider =
    StateNotifierProvider<SleepInsightsNotifier, SleepInsightsState>((ref) {
  final api = ref.watch(apiServiceProvider);
  return SleepInsightsNotifier(api);
});
