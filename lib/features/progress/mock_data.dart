/// Shared 7-day mock health data (Feb 13–19, 2026).
/// Mirrors backend/tests/weekly_logs/day1–day7/daily_log.json.
class MockHealthData {
  // ── Days (short label) ──────────────────────────────────────────────────
  static const List<String> days = ['Thu', 'Fri', 'Sat', 'Sun', 'Mon', 'Tue', 'Wed'];
  static const List<String> dates = ['2/13', '2/14', '2/15', '2/16', '2/17', '2/18', '2/19'];

  // ── Sleep ────────────────────────────────────────────────────────────────
  static const double sleepTargetHours = 8.0;
  static const List<double> sleepHours = [7.0, 6.5, 8.5, 9.0, 7.5, 6.0, 8.0];
  static const List<double> sleepScores = [68, 72, 90, 95, 78, 60, 88];
  // Deficit = actual - target  (+ve = over, -ve = under)
  static const List<double> sleepDeficit = [-1.0, -1.5, 0.5, 1.0, -0.5, -2.0, 0.0];
  // Bed/wake times in fractional hours (e.g. 23.5 = 23:30)
  static const List<double> bedHour = [23.5, 24.5, 22.0, 22.5, 23.0, 25.0, 22.5];
  static const List<double> wakeHour = [6.5, 7.0, 6.5, 7.5, 6.5, 7.0, 6.5];
  static const List<int> sleepQuality = [3, 2, 4, 4, 3, 2, 4]; // 1-4

  // ── Hydration ────────────────────────────────────────────────────────────
  static const double hydrationTargetMl = 2500.0;
  static const List<double> hydrationMl = [2200, 1800, 2100, 2400, 2600, 2300, 2700];
  static const List<double> hydrationScores = [80, 65, 76, 88, 95, 88, 98];
  // Average ml per 2-hour block: 6am, 8am, 10am, 12pm, 2pm, 4pm, 6pm, 8pm
  static const List<double> hydrationTimeBlocks = [
    260.0, 278.0, 250.0, 393.0, 57.0, 271.0, 443.0, 486.0
  ];
  static const List<String> hydrationTimeLabels = [
    '6am', '8am', '10am', '12pm', '2pm', '4pm', '6pm', '8pm'
  ];

  // ── Nutrition ────────────────────────────────────────────────────────────
  static const double calorieTarget = 2000.0;
  static const List<double> calories = [1950, 2500, 1960, 1650, 1730, 1665, 1657];
  static const List<double> protein = [133, 71, 137, 109, 135, 95, 134];
  static const List<double> carbs = [227, 372, 174, 218, 184, 183, 167];
  static const List<double> fat = [71, 99, 79, 43, 49, 67, 49];
  static const List<double> nutritionScores = [78, 58, 82, 85, 86, 80, 90];
  // Average meal calories across week
  static const double mealBreakfastAvg = 369.6;
  static const double mealLunchAvg = 594.3;
  static const double mealSnackAvg = 245.7;
  static const double mealDinnerAvg = 549.3;

  // ── Wellness ─────────────────────────────────────────────────────────────
  static const List<double> wellnessScores = [76, 62, 83, 89, 86, 76, 92];

  // ── Derived helpers ──────────────────────────────────────────────────────

  /// Compare avg of last 3 vs first 3 to determine trend.
  static bool _isImproving(List<double> series) {
    final prev3 = (series[0] + series[1] + series[2]) / 3;
    final last3 = (series[4] + series[5] + series[6]) / 3;
    return last3 > prev3 + 0.5;
  }

  static bool get sleepTrendUp => _isImproving(sleepScores);
  static bool get hydrationTrendUp => _isImproving(hydrationScores);
  static bool get nutritionTrendUp => _isImproving(nutritionScores);

  static double get sleepAvgScore =>
      sleepScores.reduce((a, b) => a + b) / sleepScores.length;
  static double get hydrationAvgScore =>
      hydrationScores.reduce((a, b) => a + b) / hydrationScores.length;
  static double get nutritionAvgScore =>
      nutritionScores.reduce((a, b) => a + b) / nutritionScores.length;

  static double get sleepGoalPct =>
      sleepHours.where((h) => h >= sleepTargetHours).length / sleepHours.length * 100;
  static double get hydrationGoalPct =>
      hydrationMl.where((m) => m >= hydrationTargetMl).length / hydrationMl.length * 100;
  static double get nutritionGoalPct =>
      nutritionScores.reduce((a, b) => a + b) / nutritionScores.length;

  // Average macros across week
  static double get avgProtein =>
      protein.reduce((a, b) => a + b) / protein.length;
  static double get avgCarbs =>
      carbs.reduce((a, b) => a + b) / carbs.length;
  static double get avgFat =>
      fat.reduce((a, b) => a + b) / fat.length;
}
