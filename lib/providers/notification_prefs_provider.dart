import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/api_service.dart';

// Notification Prefs Model
class NotificationPrefs {
  final String timezone;
  
  // Master Toggles
  final bool globalEnabled;
  final bool sleepEnabled;
  final bool nutritionEnabled;
  final bool hydrationEnabled;
  final bool darkMode;

  // Individual Toggles
  final bool wakeEnabled;
  final bool bedtimeEnabled;
  final bool breakfastEnabled;
  final bool midMorningEnabled;
  final bool lunchEnabled;
  final bool afternoonBreakEnabled;
  final bool dinnerEnabled;
  final bool postDinnerEnabled;
  final bool hydration1Enabled;
  final bool hydration2Enabled;
  final bool hydration3Enabled;
  final bool hydration4Enabled;
  final bool hydration5Enabled;
  final bool hydration6Enabled;
  final bool hydration7Enabled;
  final bool hydration8Enabled;

  // Sleep
  final String wakeTime;
  final String bedtimeTime;
  // Nutrition
  final String breakfastTime;
  final String midMorningTime;
  final String lunchTime;
  final String afternoonBreakTime;
  final String dinnerTime;
  final String postDinnerTime;
  // Hydration (8 slots)
  final String hydration1Time;
  final String hydration2Time;
  final String hydration3Time;
  final String hydration4Time;
  final String hydration5Time;
  final String hydration6Time;
  final String hydration7Time;
  final String hydration8Time;

  const NotificationPrefs({
    this.timezone            = 'Asia/Kolkata',
    this.globalEnabled       = true,
    this.sleepEnabled        = true,
    this.nutritionEnabled    = true,
    this.hydrationEnabled    = true,
    this.wakeTime            = '07:00',
    this.bedtimeTime         = '22:30',
    this.breakfastTime       = '08:00',
    this.midMorningTime      = '10:30',
    this.lunchTime           = '13:00',
    this.afternoonBreakTime  = '16:00',
    this.dinnerTime          = '19:30',
    this.postDinnerTime      = '21:00',
    this.hydration1Time      = '08:45',
    this.hydration2Time      = '10:30',
    this.hydration3Time      = '12:15',
    this.hydration4Time      = '14:00',
    this.hydration5Time      = '15:45',
    this.hydration6Time      = '17:30',
    this.hydration7Time      = '19:15',
    this.hydration8Time      = '21:00',
    this.wakeEnabled           = true,
    this.bedtimeEnabled        = true,
    this.breakfastEnabled       = true,
    this.midMorningEnabled      = true,
    this.lunchEnabled           = true,
    this.afternoonBreakEnabled  = true,
    this.dinnerEnabled          = true,
    this.postDinnerEnabled      = true,
    this.hydration1Enabled      = true,
    this.hydration2Enabled      = true,
    this.hydration3Enabled      = true,
    this.hydration4Enabled      = true,
    this.hydration5Enabled      = true,
    this.hydration6Enabled      = true,
    this.hydration7Enabled      = true,
    this.hydration8Enabled      = true,
    this.darkMode              = false,
  });

  factory NotificationPrefs.fromJson(Map<String, dynamic> j) => NotificationPrefs(
        timezone:           j['timezone']            as String? ?? 'Asia/Kolkata',
        globalEnabled:      j['global_enabled']      as bool?   ?? true,
        sleepEnabled:       j['sleep_enabled']       as bool?   ?? true,
        nutritionEnabled:    j['nutrition_enabled']    as bool?   ?? true,
        hydrationEnabled:    j['hydration_enabled']    as bool?   ?? true,
        darkMode:            j['dark_mode']            as bool?   ?? false,
        wakeTime:           j['wake_time']           as String? ?? '07:00',
        bedtimeTime:        j['bedtime_time']        as String? ?? '22:30',
        breakfastTime:      j['breakfast_time']      as String? ?? '08:00',
        midMorningTime:     j['mid_morning_time']    as String? ?? '10:30',
        lunchTime:          j['lunch_time']          as String? ?? '13:00',
        afternoonBreakTime: j['afternoon_break_time'] as String? ?? '16:00',
        dinnerTime:         j['dinner_time']         as String? ?? '19:30',
        postDinnerTime:     j['post_dinner_time']    as String? ?? '21:00',
        hydration1Time:     j['hydration_1_time']    as String? ?? '08:45',
        hydration2Time:     j['hydration_2_time']    as String? ?? '10:30',
        hydration3Time:     j['hydration_3_time']    as String? ?? '12:15',
        hydration4Time:     j['hydration_4_time']    as String? ?? '14:00',
        hydration5Time:     j['hydration_5_time']    as String? ?? '15:45',
        hydration6Time:     j['hydration_6_time']    as String? ?? '17:30',
        hydration7Time:     j['hydration_7_time']    as String? ?? '19:15',
        hydration8Time:     j['hydration_8_time']    as String? ?? '21:00',
        wakeEnabled:           j['wake_enabled']           as bool? ?? true,
        bedtimeEnabled:        j['bedtime_enabled']        as bool? ?? true,
        breakfastEnabled:       j['breakfast_enabled']       as bool? ?? true,
        midMorningEnabled:      j['mid_morning_enabled']      as bool? ?? true,
        lunchEnabled:           j['lunch_enabled']           as bool? ?? true,
        afternoonBreakEnabled:  j['afternoon_break_enabled']  as bool? ?? true,
        dinnerEnabled:          j['dinner_enabled']          as bool? ?? true,
        postDinnerEnabled:      j['post_dinner_enabled']      as bool? ?? true,
        hydration1Enabled:      j['hydration_1_enabled']      as bool? ?? true,
        hydration2Enabled:      j['hydration_2_enabled']      as bool? ?? true,
        hydration3Enabled:      j['hydration_3_enabled']      as bool? ?? true,
        hydration4Enabled:      j['hydration_4_enabled']      as bool? ?? true,
        hydration5Enabled:      j['hydration_5_enabled']      as bool? ?? true,
        hydration6Enabled:      j['hydration_6_enabled']      as bool? ?? true,
        hydration7Enabled:      j['hydration_7_enabled']      as bool? ?? true,
        hydration8Enabled:      j['hydration_8_enabled']      as bool? ?? true,
      );

  List<String> get hydrationTimes => [
        hydration1Time, hydration2Time, hydration3Time, hydration4Time,
        hydration5Time, hydration6Time, hydration7Time, hydration8Time,
      ];

  Map<String, String> get mealTimes => {
        'breakfast':       breakfastTime,
        'mid_morning':     midMorningTime,
        'lunch':           lunchTime,
        'afternoon_break': afternoonBreakTime,
        'dinner':          dinnerTime,
        'post_dinner':     postDinnerTime,
      };

  Map<String, dynamic> toJson() => {
        'timezone':            timezone,
        'global_enabled':      globalEnabled,
        'sleep_enabled':       sleepEnabled,
        'nutrition_enabled':   nutritionEnabled,
        'hydration_enabled':   hydrationEnabled,
        'dark_mode':           darkMode,
        'wake_time':           wakeTime,
        'bedtime_time':        bedtimeTime,
        'breakfast_time':      breakfastTime,
        'mid_morning_time':    midMorningTime,
        'lunch_time':          lunchTime,
        'afternoon_break_time': afternoonBreakTime,
        'dinner_time':         dinnerTime,
        'post_dinner_time':    postDinnerTime,
        'hydration_1_time':    hydration1Time,
        'hydration_2_time':    hydration2Time,
        'hydration_3_time':    hydration3Time,
        'hydration_4_time':    hydration4Time,
        'hydration_5_time':    hydration5Time,
        'hydration_6_time':    hydration6Time,
        'hydration_7_time':    hydration7Time,
        'hydration_8_time':    hydration8Time,
        'wake_enabled':           wakeEnabled,
        'bedtime_enabled':        bedtimeEnabled,
        'breakfast_enabled':       breakfastEnabled,
        'mid_morning_enabled':      midMorningEnabled,
        'lunch_enabled':           lunchEnabled,
        'afternoon_break_enabled':  afternoonBreakEnabled,
        'dinner_enabled':          dinnerEnabled,
        'post_dinner_enabled':      postDinnerEnabled,
        'hydration_1_enabled':      hydration1Enabled,
        'hydration_2_enabled':      hydration2Enabled,
        'hydration_3_enabled':      hydration3Enabled,
        'hydration_4_enabled':      hydration4Enabled,
        'hydration_5_enabled':      hydration5Enabled,
        'hydration_6_enabled':      hydration6Enabled,
        'hydration_7_enabled':      hydration7Enabled,
        'hydration_8_enabled':      hydration8Enabled,
      };

  NotificationPrefs copyWith({
    String? timezone,
    bool? globalEnabled,
    bool? sleepEnabled,
    bool? nutritionEnabled,
    bool? hydrationEnabled,
    bool? darkMode,
    String? wakeTime,
    String? bedtimeTime,
    String? breakfastTime,
    String? midMorningTime,
    String? lunchTime,
    String? afternoonBreakTime,
    String? dinnerTime,
    String? postDinnerTime,
    String? hydration1Time,
    String? hydration2Time,
    String? hydration3Time,
    String? hydration4Time,
    String? hydration5Time,
    String? hydration6Time,
    String? hydration7Time,
    String? hydration8Time,
    bool? wakeEnabled,
    bool? bedtimeEnabled,
    bool? breakfastEnabled,
    bool? midMorningEnabled,
    bool? lunchEnabled,
    bool? afternoonBreakEnabled,
    bool? dinnerEnabled,
    bool? postDinnerEnabled,
    bool? hydration1Enabled,
    bool? hydration2Enabled,
    bool? hydration3Enabled,
    bool? hydration4Enabled,
    bool? hydration5Enabled,
    bool? hydration6Enabled,
    bool? hydration7Enabled,
    bool? hydration8Enabled,
  }) =>
      NotificationPrefs(
        timezone:           timezone           ?? this.timezone,
        globalEnabled:      globalEnabled      ?? this.globalEnabled,
        sleepEnabled:       sleepEnabled       ?? this.sleepEnabled,
        nutritionEnabled:    nutritionEnabled    ?? this.nutritionEnabled,
        hydrationEnabled:    hydrationEnabled    ?? this.hydrationEnabled,
        darkMode:            darkMode            ?? this.darkMode,
        wakeTime:           wakeTime           ?? this.wakeTime,
        bedtimeTime:        bedtimeTime        ?? this.bedtimeTime,
        breakfastTime:      breakfastTime      ?? this.breakfastTime,
        midMorningTime:     midMorningTime     ?? this.midMorningTime,
        lunchTime:          lunchTime          ?? this.lunchTime,
        afternoonBreakTime: afternoonBreakTime ?? this.afternoonBreakTime,
        dinnerTime:         dinnerTime         ?? this.dinnerTime,
        postDinnerTime:     postDinnerTime     ?? this.postDinnerTime,
        hydration1Time:     hydration1Time     ?? this.hydration1Time,
        hydration2Time:     hydration2Time     ?? this.hydration2Time,
        hydration3Time:     hydration3Time     ?? this.hydration3Time,
        hydration4Time:     hydration4Time     ?? this.hydration4Time,
        hydration5Time:     hydration5Time     ?? this.hydration5Time,
        hydration6Time:     hydration6Time     ?? this.hydration6Time,
        hydration7Time:     hydration7Time     ?? this.hydration7Time,
        hydration8Time:     hydration8Time     ?? this.hydration8Time,
        wakeEnabled:           wakeEnabled           ?? this.wakeEnabled,
        bedtimeEnabled:        bedtimeEnabled        ?? this.bedtimeEnabled,
        breakfastEnabled:       breakfastEnabled       ?? this.breakfastEnabled,
        midMorningEnabled:      midMorningEnabled      ?? this.midMorningEnabled,
        lunchEnabled:           lunchEnabled           ?? this.lunchEnabled,
        afternoonBreakEnabled:  afternoonBreakEnabled  ?? this.afternoonBreakEnabled,
        dinnerEnabled:          dinnerEnabled          ?? this.dinnerEnabled,
        postDinnerEnabled:      postDinnerEnabled      ?? this.postDinnerEnabled,
        hydration1Enabled:      hydration1Enabled      ?? this.hydration1Enabled,
        hydration2Enabled:      hydration2Enabled      ?? this.hydration2Enabled,
        hydration3Enabled:      hydration3Enabled      ?? this.hydration3Enabled,
        hydration4Enabled:      hydration4Enabled      ?? this.hydration4Enabled,
        hydration5Enabled:      hydration5Enabled      ?? this.hydration5Enabled,
        hydration6Enabled:      hydration6Enabled      ?? this.hydration6Enabled,
        hydration7Enabled:      hydration7Enabled      ?? this.hydration7Enabled,
        hydration8Enabled:      hydration8Enabled      ?? this.hydration8Enabled,
      );
}

class NotificationPrefsNotifier
    extends StateNotifier<AsyncValue<NotificationPrefs>> {
  static const _tag = '🔔 [NotifPrefs]';

  NotificationPrefsNotifier(this._api)
      : super(const AsyncValue.loading()) {
    _load();
  }

  final HealthApiService _api;

  Future<void> _load() async {
    try {
      final resp = await _api.getNotificationPrefs();
      final raw  = resp['preferences'] as Map<String, dynamic>? ?? resp;
      state = AsyncValue.data(NotificationPrefs.fromJson(raw));
    } catch (e) {
      state = const AsyncValue.data(NotificationPrefs());
    }
  }

  Future<void> reload() => _load();

  Future<bool> save(NotificationPrefs prefs) async {
    try {
      await _api.saveNotificationPrefs(prefs.toJson());
      state = AsyncValue.data(prefs);
      return true;
    } catch (e) {
      return false;
    }
  }
}

final notificationPrefsProvider = StateNotifierProvider<
    NotificationPrefsNotifier, AsyncValue<NotificationPrefs>>(
  (ref) => NotificationPrefsNotifier(HealthApiService()),
);
