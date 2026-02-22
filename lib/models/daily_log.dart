// Models for the daily health log returned by /log/* endpoints.

class SleepLog {
  final String? entryMode;
  final String? source;
  final String? bedTime;
  final String? wakeTime;
  final double? hours;
  final String? loggedAt;

  const SleepLog({
    this.entryMode,
    this.source,
    this.bedTime,
    this.wakeTime,
    this.hours,
    this.loggedAt,
  });

  factory SleepLog.fromJson(Map<String, dynamic> j) => SleepLog(
        entryMode: j['entry_mode'],
        source:    j['source'],
        bedTime:   j['bed_time'],
        wakeTime:  j['wake_time'],
        hours:     (j['hours'] as num?)?.toDouble(),
        loggedAt:  j['logged_at'],
      );
}

class HydrationEntry {
  final int amountMl;
  final String? estimatedTime;
  final String loggedTime;

  const HydrationEntry({
    required this.amountMl,
    this.estimatedTime,
    required this.loggedTime,
  });

  factory HydrationEntry.fromJson(Map<String, dynamic> j) => HydrationEntry(
        amountMl:      (j['amount_ml'] as num).toInt(),
        estimatedTime: j['estimated_time'] as String?,
        loggedTime:    j['logged_time'] ?? j['time'] ?? '',
      );
}

class HydrationLog {
  final int totalMl;
  final List<HydrationEntry> entries;

  const HydrationLog({required this.totalMl, required this.entries});

  factory HydrationLog.fromJson(Map<String, dynamic> j) => HydrationLog(
        totalMl: (j['total_ml'] as num?)?.toInt() ?? 0,
        entries: (j['entries'] as List<dynamic>? ?? [])
            .map((e) => HydrationEntry.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class FoodItem {
  final String name;
  final double cal;
  final double protein;
  final double carbs;
  final double fat;

  const FoodItem({
    required this.name,
    required this.cal,
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  factory FoodItem.fromJson(Map<String, dynamic> j) => FoodItem(
        name:    j['name'] ?? '',
        cal:     (j['cal']     as num?)?.toDouble() ?? 0,
        protein: (j['protein'] as num?)?.toDouble() ?? 0,
        carbs:   (j['carbs']   as num?)?.toDouble() ?? 0,
        fat:     (j['fat']     as num?)?.toDouble() ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'name':    name,
        'cal':     cal,
        'protein': protein,
        'carbs':   carbs,
        'fat':     fat,
      };
}

class NutritionEntry {
  final String mealType;
  final String? estimatedTime;
  final String loggedTime;
  final List<FoodItem> items;
  final double mealCalories;

  const NutritionEntry({
    required this.mealType,
    this.estimatedTime,
    required this.loggedTime,
    required this.items,
    required this.mealCalories,
  });

  factory NutritionEntry.fromJson(Map<String, dynamic> j) => NutritionEntry(
        mealType:      j['meal_type'] ?? '',
        estimatedTime: j['estimated_time'] as String?,
        loggedTime:    j['logged_time'] ?? j['time'] ?? '',
        items:         (j['items'] as List<dynamic>? ?? [])
            .map((e) => FoodItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        mealCalories: (j['meal_calories'] as num?)?.toDouble() ?? 0,
      );
}

class NutritionTotals {
  final double calories;
  final double protein;
  final double carbs;
  final double fat;

  const NutritionTotals({
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  factory NutritionTotals.fromJson(Map<String, dynamic> j) => NutritionTotals(
        calories: (j['calories'] as num?)?.toDouble() ?? 0,
        protein:  (j['protein']  as num?)?.toDouble() ?? 0,
        carbs:    (j['carbs']    as num?)?.toDouble() ?? 0,
        fat:      (j['fat']      as num?)?.toDouble() ?? 0,
      );

  static NutritionTotals get zero =>
      const NutritionTotals(calories: 0, protein: 0, carbs: 0, fat: 0);
}

class NutritionLog {
  final List<NutritionEntry> entries;
  final NutritionTotals totals;

  const NutritionLog({required this.entries, required this.totals});

  factory NutritionLog.fromJson(Map<String, dynamic> j) => NutritionLog(
        entries: (j['entries'] as List<dynamic>? ?? [])
            .map((e) => NutritionEntry.fromJson(e as Map<String, dynamic>))
            .toList(),
        totals: j['totals'] != null
            ? NutritionTotals.fromJson(j['totals'] as Map<String, dynamic>)
            : NutritionTotals.zero,
      );
}

class DailyScores {
  final int sleep;
  final int hydration;
  final int nutrition;
  final int wellness;

  const DailyScores({
    required this.sleep,
    required this.hydration,
    required this.nutrition,
    required this.wellness,
  });

  factory DailyScores.fromJson(Map<String, dynamic> j) => DailyScores(
        sleep:     (j['sleep']     as num?)?.toInt() ?? 0,
        hydration: (j['hydration'] as num?)?.toInt() ?? 0,
        nutrition: (j['nutrition'] as num?)?.toInt() ?? 0,
        wellness:  (j['wellness']  as num?)?.toInt() ?? 0,
      );

  static DailyScores get zero =>
      const DailyScores(sleep: 0, hydration: 0, nutrition: 0, wellness: 0);
}

class DailyLog {
  final String firebaseUid;
  final String date;
  final SleepLog? sleep;
  final HydrationLog? hydration;
  final NutritionLog? nutrition;
  final DailyScores scores;

  const DailyLog({
    required this.firebaseUid,
    required this.date,
    this.sleep,
    this.hydration,
    this.nutrition,
    required this.scores,
  });

  factory DailyLog.fromJson(Map<String, dynamic> j) => DailyLog(
        firebaseUid: j['firebase_uid'] ?? '',
        date:        j['date'] ?? '',
        sleep:       j['sleep'] != null
            ? SleepLog.fromJson(j['sleep'] as Map<String, dynamic>)
            : null,
        hydration:   j['hydration'] != null
            ? HydrationLog.fromJson(j['hydration'] as Map<String, dynamic>)
            : null,
        nutrition:   j['nutrition'] != null
            ? NutritionLog.fromJson(j['nutrition'] as Map<String, dynamic>)
            : null,
        scores:      j['scores'] != null
            ? DailyScores.fromJson(j['scores'] as Map<String, dynamic>)
            : DailyScores.zero,
      );
}
