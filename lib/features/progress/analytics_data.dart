/// Parsed analytics response from GET /analytics/weekly?uid=...&week=1-4
class AnalyticsData {
  // ── Shared ────────────────────────────────────────────────────────────────
  final String weekLabel;      // "Week 3" | "Rolling 7 Days"
  final String dateRange;      // "Feb 15 – Feb 21, 2026"
  final List<String> dates;    // ["2026-02-15", ...]
  final List<String> dayLabels;// ["Sun", "Mon", ...]
  final int nDays;

  // ── Sleep ─────────────────────────────────────────────────────────────────
  final List<double> sleepHours;
  final List<double> sleepScores;
  final List<double> sleepDeficit;          // per-day hours vs target
  final List<double> bedHour;               // fractional 24-hr
  final List<double> wakeHour;
  final List<double> cumulativeSleepDeficit;
  final double sleepAvgHours;
  final double sleepAvgScore;
  final double sleepTarget;
  final int    sleepGoalDays;
  final bool   sleepTrendUp;

  // ── Hydration ─────────────────────────────────────────────────────────────
  final List<double> hydrationMl;
  final List<double> hydrationScores;
  final List<double> hydrationTimeBlocks;
  final List<String> hydrationTimeLabels;
  final double hydrationAvgMl;
  final double hydrationAvgScore;
  final double hydrationTarget;
  final int    hydrationGoalDays;
  final bool   hydrationTrendUp;

  // ── Nutrition ─────────────────────────────────────────────────────────────
  final List<double> calories;
  final List<double> nutritionScores;
  final List<double> protein;
  final List<double> carbs;
  final List<double> fat;
  final double calorieTarget;
  final double avgCalories;
  final double avgProtein;
  final double avgCarbs;
  final double avgFat;
  final double nutritionAvgScore;
  final bool   nutritionTrendUp;
  final double mealBreakfastAvg;
  final double mealMidMorningAvg;
  final double mealLunchAvg;
  final double mealAfternoonBreakAvg;
  final double mealDinnerAvg;
  final double mealPostDinnerAvg;

  // ── Wellness ──────────────────────────────────────────────────────────────
  final List<double> wellnessScores;
  final double wellnessAvg;
  final bool   wellnessTrendUp;

  const AnalyticsData({
    required this.weekLabel,
    required this.dateRange,
    required this.dates,
    required this.dayLabels,
    required this.nDays,
    required this.sleepHours,
    required this.sleepScores,
    required this.sleepDeficit,
    required this.bedHour,
    required this.wakeHour,
    required this.cumulativeSleepDeficit,
    required this.sleepAvgHours,
    required this.sleepAvgScore,
    required this.sleepTarget,
    required this.sleepGoalDays,
    required this.sleepTrendUp,
    required this.hydrationMl,
    required this.hydrationScores,
    required this.hydrationTimeBlocks,
    required this.hydrationTimeLabels,
    required this.hydrationAvgMl,
    required this.hydrationAvgScore,
    required this.hydrationTarget,
    required this.hydrationGoalDays,
    required this.hydrationTrendUp,
    required this.calories,
    required this.nutritionScores,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.calorieTarget,
    required this.avgCalories,
    required this.avgProtein,
    required this.avgCarbs,
    required this.avgFat,
    required this.nutritionAvgScore,
    required this.nutritionTrendUp,
    required this.mealBreakfastAvg,
    required this.mealMidMorningAvg,
    required this.mealLunchAvg,
    required this.mealAfternoonBreakAvg,
    required this.mealDinnerAvg,
    required this.mealPostDinnerAvg,
    required this.wellnessScores,
    required this.wellnessAvg,
    required this.wellnessTrendUp,
  });

  // ── fromJson ──────────────────────────────────────────────────────────────
  factory AnalyticsData.fromJson(Map<String, dynamic> j) {
    List<double> _dbls(dynamic list) =>
        (list as List<dynamic>? ?? [])
            .map<double>((e) => (e as num?)?.toDouble() ?? 0)
            .toList();

    List<double> _field(dynamic list, String key) =>
        (list as List<dynamic>? ?? [])
            .map<double>((e) =>
                ((e as Map<String, dynamic>)[key] as num?)?.toDouble() ?? 0)
            .toList();

    List<String> _strs(dynamic list) =>
        (list as List<dynamic>? ?? []).map<String>((e) => e?.toString() ?? '').toList();

    double _d(dynamic v, [double def = 0]) => (v as num?)?.toDouble() ?? def;
    int    _i(dynamic v, [int    def = 0]) => (v as num?)?.toInt()    ?? def;

    final sleep     = j['sleep']     as Map<String, dynamic>? ?? {};
    final hyd       = j['hydration'] as Map<String, dynamic>? ?? {};
    final nutr      = j['nutrition'] as Map<String, dynamic>? ?? {};
    final macros    = nutr['avg_macro']         as Map<String, dynamic>? ?? {};
    final mealCals  = nutr['avg_meal_calories'] as Map<String, dynamic>? ?? {};
    final well      = j['wellness']   as Map<String, dynamic>? ?? {};

    final sleepDaily = sleep['daily'] as List<dynamic>? ?? [];
    final hydDaily   = hyd['daily']   as List<dynamic>? ?? [];
    final nutrDaily  = nutr['daily']  as List<dynamic>? ?? [];

    // Build cumulative deficit from per-day deficits if backend omits it
    final rawCum = _dbls(sleep['cumulative_deficit']);
    final perDay = _field(sleepDaily, 'deficit_hours');
    List<double> cumDef;
    if (rawCum.isNotEmpty) {
      cumDef = rawCum;
    } else {
      double run = 0;
      cumDef = perDay.map((d) { run += d; return run; }).toList();
    }

    final wellScores = _dbls(well['scores']);

    return AnalyticsData(
      weekLabel:  j['week_label']?.toString() ?? 'Week',
      dateRange:  j['date_range']?.toString() ?? '',
      dates:      _strs(j['days']),
      dayLabels:  _strs(j['day_labels']),
      nDays:      _i(j['n_days'], sleepDaily.length),

      // sleep
      sleepHours:             _field(sleepDaily, 'hours'),
      sleepScores:            _field(sleepDaily, 'score'),
      sleepDeficit:           perDay,
      bedHour:                _field(sleepDaily, 'bed_hour'),
      wakeHour:               _field(sleepDaily, 'wake_hour'),
      cumulativeSleepDeficit: cumDef,
      sleepAvgHours:          _d(sleep['avg_hours']),
      sleepAvgScore:          _d(sleep['avg_score']),
      sleepTarget:            _d(sleep['target_hours'], 8),
      sleepGoalDays:          _i(sleep['goal_met_days']),
      sleepTrendUp:           (sleep['trend'] ?? '') == 'improving',

      // hydration
      hydrationMl:           _field(hydDaily, 'total_ml'),
      hydrationScores:       _field(hydDaily, 'score'),
      hydrationTimeBlocks:   _dbls(hyd['avg_time_blocks']),
      hydrationTimeLabels:   _strs(hyd['time_block_labels']),
      hydrationAvgMl:        _d(hyd['avg_ml']),
      hydrationAvgScore:     _d(hyd['avg_score']),
      hydrationTarget:       _d(hyd['target_ml'], 2500),
      hydrationGoalDays:     _i(hyd['goal_met_days']),
      hydrationTrendUp:      (hyd['trend'] ?? '') == 'improving',

      // nutrition
      calories:              _field(nutrDaily, 'calories'),
      nutritionScores:       _field(nutrDaily, 'score'),
      protein:               _field(nutrDaily, 'protein'),
      carbs:                 _field(nutrDaily, 'carbs'),
      fat:                   _field(nutrDaily, 'fat'),
      calorieTarget:         _d(nutr['calorie_target'], 2000),
      avgCalories:           _d(nutr['avg_calories']),
      avgProtein:            _d(macros['protein_g']),
      avgCarbs:              _d(macros['carbs_g']),
      avgFat:                _d(macros['fat_g']),
      nutritionAvgScore:     _d(nutr['avg_score']),
      nutritionTrendUp:      (nutr['trend'] ?? '') == 'improving',
      mealBreakfastAvg:      _d(mealCals['breakfast']),
      mealMidMorningAvg:     _d(mealCals['mid_morning']),
      mealLunchAvg:          _d(mealCals['lunch']),
      mealAfternoonBreakAvg: _d(mealCals['afternoon_break']),
      mealDinnerAvg:         _d(mealCals['dinner']),
      mealPostDinnerAvg:     _d(mealCals['post_dinner']),

      wellnessScores: wellScores,
      wellnessAvg:    _d(well['avg']),
      wellnessTrendUp:(well['trend'] ?? '') == 'improving',
    );
  }

  /// Safe indexed access into any list.
  double safeAt(List<double> list, int i) => i < list.length ? list[i] : 0;

  /// Convenience – return true nDays (capped at list length).
  int get count => nDays > 0 ? nDays : dayLabels.length;
}
