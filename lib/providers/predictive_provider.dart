import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/api_service.dart';
import 'user_provider.dart';

// Predictive Data Models

class SleepRiskData {
  final double riskPercent;
  final String riskLabel;
  final String riskLevel;
  final double avgSleep3d;
  final double stdDev;
  final double cumDeficit;
  final String? message;

  const SleepRiskData({
    required this.riskPercent,
    required this.riskLabel,
    required this.riskLevel,
    required this.avgSleep3d,
    required this.stdDev,
    required this.cumDeficit,
    this.message,
  });

  factory SleepRiskData.fromMap(Map<String, dynamic> m) {
    final feats = (m['features'] as Map?) ?? {};
    return SleepRiskData(
      riskPercent: (m['risk_percent'] as num?)?.toDouble() ?? 0,
      riskLabel:   (m['risk_label']   as String?) ?? 'Unknown',
      riskLevel:   (m['risk_level']   as String?) ?? 'unknown',
      avgSleep3d:  (feats['avg_sleep_3d'] as num?)?.toDouble() ?? 0,
      stdDev:      (feats['std_dev']      as num?)?.toDouble() ?? 0,
      cumDeficit:  (feats['cum_deficit']  as num?)?.toDouble() ?? 0,
      message:     m['message'] as String?,
    );
  }
}

class ScatterPoint {
  final String date;
  final double bedTimeFrac;
  final String bedTimeLabel;
  final double sleepHours;
  final int cluster;
  final String clusterName;
  final String clusterColor;

  const ScatterPoint({
    required this.date,
    required this.bedTimeFrac,
    required this.bedTimeLabel,
    required this.sleepHours,
    required this.cluster,
    required this.clusterName,
    required this.clusterColor,
  });

  factory ScatterPoint.fromMap(Map<String, dynamic> m) => ScatterPoint(
        date:          (m['date']          as String?) ?? '',
        bedTimeFrac:   (m['bed_time_frac'] as num?)?.toDouble() ?? 0,
        bedTimeLabel:  (m['bed_time_label'] as String?) ?? '',
        sleepHours:    (m['sleep_hours']   as num?)?.toDouble() ?? 0,
        cluster:       (m['cluster']        as int?) ?? 0,
        clusterName:   (m['cluster_name']   as String?) ?? '',
        clusterColor:  (m['cluster_color']  as String?) ?? '#94A3B8',
      );
}

class SleepClusterData {
  final List<ScatterPoint> points;
  final Map<String, int> clusterCounts;
  final String? message;

  const SleepClusterData({
    required this.points,
    required this.clusterCounts,
    this.message,
  });

  factory SleepClusterData.fromMap(Map<String, dynamic> m) {
    final pts = ((m['scatter_points'] as List?) ?? [])
        .map((e) => ScatterPoint.fromMap(e as Map<String, dynamic>))
        .toList();
    final counts = <String, int>{};
    (m['cluster_counts'] as Map? ?? {}).forEach((k, v) {
      counts[k.toString()] = (v as num).toInt();
    });
    return SleepClusterData(
      points:        pts,
      clusterCounts: counts,
      message:       m['message'] as String?,
    );
  }
}

class HydrationDayPoint {
  final String date;
  final int totalMl;
  final double avgHour;
  final String avgHourLabel;
  final int cluster;
  final String clusterName;
  final String clusterColor;

  const HydrationDayPoint({
    required this.date,
    required this.totalMl,
    required this.avgHour,
    required this.avgHourLabel,
    required this.cluster,
    required this.clusterName,
    required this.clusterColor,
  });

  factory HydrationDayPoint.fromMap(Map<String, dynamic> m) => HydrationDayPoint(
        date:         (m['date']          as String?) ?? '',
        totalMl:      (m['total_ml']       as num?)?.toInt() ?? 0,
        avgHour:      (m['avg_hour']        as num?)?.toDouble() ?? 0,
        avgHourLabel: (m['avg_hour_label']  as String?) ?? '',
        cluster:      (m['cluster']         as int?) ?? 0,
        clusterName:  (m['cluster_name']    as String?) ?? '',
        clusterColor: (m['cluster_color']   as String?) ?? '#94A3B8',
      );
}

class HydrationClusterData {
  final List<HydrationDayPoint> points;
  final Map<String, int> clusterCounts;
  final String? message;

  const HydrationClusterData({
    required this.points,
    required this.clusterCounts,
    this.message,
  });

  factory HydrationClusterData.fromMap(Map<String, dynamic> m) {
    final pts = ((m['daily_points'] as List?) ?? [])
        .map((e) => HydrationDayPoint.fromMap(e as Map<String, dynamic>))
        .toList();
    final counts = <String, int>{};
    (m['cluster_counts'] as Map? ?? {}).forEach((k, v) {
      counts[k.toString()] = (v as num).toInt();
    });
    return HydrationClusterData(
      points:        pts,
      clusterCounts: counts,
      message:       m['message'] as String?,
    );
  }
}

class WeightPoint {
  final String day;
  final double weight;
  const WeightPoint({required this.day, required this.weight});
  factory WeightPoint.fromMap(Map<String, dynamic> m) => WeightPoint(
        day:    (m['day']    as String?) ?? '',
        weight: (m['weight'] as num?)?.toDouble() ?? 0,
      );
}

class WeightProjectionData {
  final List<WeightPoint> points;
  final double weeklyChangeKg;
  final double currentWeight;
  final double avgCalorieDeficit;
  final String trend;
  final String? message;

  const WeightProjectionData({
    required this.points,
    required this.weeklyChangeKg,
    required this.currentWeight,
    required this.avgCalorieDeficit,
    required this.trend,
    this.message,
  });

  factory WeightProjectionData.fromMap(Map<String, dynamic> m) {
    final pts = ((m['projection_points'] as List?) ?? [])
        .map((e) => WeightPoint.fromMap(e as Map<String, dynamic>))
        .toList();
    return WeightProjectionData(
      points:            pts,
      weeklyChangeKg:    (m['weekly_change_kg']    as num?)?.toDouble() ?? 0,
      currentWeight:     (m['current_weight']      as num?)?.toDouble() ?? 70,
      avgCalorieDeficit: (m['avg_calorie_deficit'] as num?)?.toDouble() ?? 0,
      trend:             (m['trend']               as String?) ?? 'stable',
      message:           m['message'] as String?,
    );
  }
}

class PredictiveData {
  final int daysAnalyzed;
  final SleepRiskData sleepRisk;
  final SleepClusterData sleepClusters;
  final HydrationClusterData hydrationClusters;
  final WeightProjectionData weightProjection;

  const PredictiveData({
    required this.daysAnalyzed,
    required this.sleepRisk,
    required this.sleepClusters,
    required this.hydrationClusters,
    required this.weightProjection,
  });

  factory PredictiveData.fromMap(Map<String, dynamic> m) => PredictiveData(
        daysAnalyzed:       (m['days_analyzed']      as int?) ?? 0,
        sleepRisk:          SleepRiskData.fromMap(m['sleep_risk']         as Map<String, dynamic>),
        sleepClusters:      SleepClusterData.fromMap(m['sleep_clusters']  as Map<String, dynamic>),
        hydrationClusters:  HydrationClusterData.fromMap(m['hydration_clusters'] as Map<String, dynamic>),
        weightProjection:   WeightProjectionData.fromMap(m['weight_projection']  as Map<String, dynamic>),
      );
}

// Predictive State

class PredictiveState {
  final PredictiveData? data;
  final bool isLoading;
  final String? error;

  const PredictiveState({this.data, this.isLoading = false, this.error});

  PredictiveState copyWith({
    PredictiveData? data,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) =>
      PredictiveState(
        data:      data      ?? this.data,
        isLoading: isLoading ?? this.isLoading,
        error:     clearError ? null : (error ?? this.error),
      );
}

// Predictive Notifier

class PredictiveNotifier extends StateNotifier<PredictiveState> {
  final HealthApiService _api;
  PredictiveNotifier(this._api) : super(const PredictiveState());

  Future<void> load() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final raw  = await _api.getPredictiveAnalysis();
      final data = PredictiveData.fromMap(raw);
      state = state.copyWith(isLoading: false, data: data);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> refresh() => load();
}

// Predictive Provider
final predictiveProvider =
    StateNotifierProvider<PredictiveNotifier, PredictiveState>((ref) {
  final api = ref.watch(apiServiceProvider);
  return PredictiveNotifier(api);
});
