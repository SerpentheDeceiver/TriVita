/// Computed health targets returned by the backend /profile/create endpoint.
class ComputedTargets {
  final int calorieTarget;
  final int waterTargetMl;
  final int proteinTargetG;
  final double sleepTargetHours;
  final String sleepTime;
  final String wakeTime;
  final int bmr;
  final int tdee;
  final double targetWeightChangeKg;
  final int timelineWeeks;

  const ComputedTargets({
    required this.calorieTarget,
    required this.waterTargetMl,
    required this.proteinTargetG,
    required this.sleepTargetHours,
    required this.sleepTime,
    required this.wakeTime,
    required this.bmr,
    required this.tdee,
    this.targetWeightChangeKg = 0.0,
    this.timelineWeeks = 12,
  });

  factory ComputedTargets.fromJson(Map<String, dynamic> j) => ComputedTargets(
        calorieTarget:       (j['calorie_target']       as num?)?.toInt()    ?? 2000,
        waterTargetMl:       (j['water_target_ml']      as num?)?.toInt()    ?? 2500,
        proteinTargetG:      ((j['protein_target_g'] ?? j['protein_target']) as num?)?.toInt() ?? 112,
        sleepTargetHours:    (j['sleep_target_hours']   as num?)?.toDouble() ?? 8.0,
        sleepTime:           j['sleep_time']  as String? ?? '10:00 PM',
        wakeTime:            j['wake_time']   as String? ?? '6:00 AM',
        bmr:                 (j['bmr']                  as num?)?.toInt()    ?? 0,
        tdee:                (j['tdee']                 as num?)?.toInt()    ?? 0,
        targetWeightChangeKg:(j['target_weight_change_kg'] as num?)?.toDouble() ?? 0.0,
        timelineWeeks:       (j['timeline_weeks']       as num?)?.toInt()    ?? 12,
      );

  Map<String, dynamic> toJson() => {
        'calorie_target': calorieTarget,
        'water_target_ml': waterTargetMl,
        'protein_target_g': proteinTargetG,
        'sleep_target_hours': sleepTargetHours,
        'sleep_time': sleepTime,
        'wake_time': wakeTime,
        'bmr': bmr,
        'tdee': tdee,
        'target_weight_change_kg': targetWeightChangeKg,
        'timeline_weeks': timelineWeeks,
      };

  /// Fallback defaults when backend is unavailable.
  static ComputedTargets get defaults => const ComputedTargets(
        calorieTarget: 2000,
        waterTargetMl: 2500,
        proteinTargetG: 112,
        sleepTargetHours: 8.0,
        sleepTime: '10:00 PM',
        wakeTime: '6:00 AM',
        bmr: 1650,
        tdee: 2300,
        targetWeightChangeKg: 0.0,
        timelineWeeks: 12,
      );
}

class UserProfile {
  final String id;
  final String name;
  final String email;
  final int age;
  final String gender;
  final double weight;
  final double height;
  final String weightGoal;
  final double targetWeightChangeKg;
  final int targetTimelineWeeks;
  final String activityLevel;
  final String lifestyle;
  final int sleepGoal;
  // Sleep schedule fields
  final String sleepTime;
  final String wakeTime;
  // Computed targets from backend
  final ComputedTargets targets;
  final String? createdAt;
  final String? updatedAt;
  
  UserProfile({
    required this.id,
    required this.name,
    required this.email,
    required this.age,
    required this.gender,
    required this.weight,
    required this.height,
    this.weightGoal = 'maintain',
    this.targetWeightChangeKg = 0,
    this.targetTimelineWeeks = 12,
    this.activityLevel = 'moderate',
    this.lifestyle = 'moderate',
    this.sleepGoal = 8,
    this.sleepTime = '10:00 PM',
    this.wakeTime = '6:00 AM',
    ComputedTargets? targets,
    this.createdAt,
    this.updatedAt,
  }) : targets = targets ?? ComputedTargets.defaults;
  
  factory UserProfile.fromJson(Map<String, dynamic> json) {
    // Support both old /users/create response shape and new /profile/create shape
    final targetsRaw = json['targets'] as Map<String, dynamic>?;
    return UserProfile(
      id: json['user_id'] ?? json['id'] ?? json['firebase_uid'] ?? '',
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      age: json['age'] ?? 25,
      gender: json['gender'] ?? 'male',
      weight: (json['weight'] ?? json['weight_kg'] ?? 70).toDouble(),
      height: (json['height'] ?? json['height_cm'] ?? 170).toDouble(),
      weightGoal: json['weight_goal'] ?? json['goal'] ?? 'maintain',
      targetWeightChangeKg: (json['target_weight_change_kg'] ?? 0).toDouble(),
      targetTimelineWeeks: json['target_timeline_weeks'] ?? json['timeline_weeks'] ?? 12,
      activityLevel: json['activity_level'] ?? 'moderate',
      lifestyle: json['lifestyle'] ?? 'moderate',
      sleepGoal: ((json['sleep_goal'] ?? json['sleep_target_hours'] ?? 8)).toInt(),
      sleepTime: json['sleep_time'] ?? targetsRaw?['sleep_time'] ?? '10:00 PM',
      wakeTime: json['wake_time'] ?? targetsRaw?['wake_time'] ?? '6:00 AM',
      targets: targetsRaw != null
          ? ComputedTargets.fromJson(targetsRaw)
          : ComputedTargets.defaults,
      createdAt: json['created_at'],
      updatedAt: json['updated_at'],
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'user_id': id,
      'name': name,
      'email': email,
      'age': age,
      'gender': gender.toLowerCase(),
      'weight_kg': weight,
      'height_cm': height,
      'goal': weightGoal,
      'target_weight_change_kg': targetWeightChangeKg,
      'timeline_weeks': targetTimelineWeeks,
      'activity_level': activityLevel,
      'sleep_target_hours': sleepGoal.toDouble(),
      'sleep_time': sleepTime,
      'wake_time': wakeTime,
    };
  }
  
  UserProfile copyWith({
    String? id,
    String? name,
    String? email,
    int? age,
    String? gender,
    double? weight,
    double? height,
    String? weightGoal,
    double? targetWeightChangeKg,
    int? targetTimelineWeeks,
    String? activityLevel,
    String? lifestyle,
    int? sleepGoal,
    String? sleepTime,
    String? wakeTime,
    ComputedTargets? targets,
  }) {
    return UserProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      age: age ?? this.age,
      gender: gender ?? this.gender,
      weight: weight ?? this.weight,
      height: height ?? this.height,
      weightGoal: weightGoal ?? this.weightGoal,
      targetWeightChangeKg: targetWeightChangeKg ?? this.targetWeightChangeKg,
      targetTimelineWeeks: targetTimelineWeeks ?? this.targetTimelineWeeks,
      activityLevel: activityLevel ?? this.activityLevel,
      lifestyle: lifestyle ?? this.lifestyle,
      sleepGoal: sleepGoal ?? this.sleepGoal,
      sleepTime: sleepTime ?? this.sleepTime,
      wakeTime: wakeTime ?? this.wakeTime,
      targets: targets ?? this.targets,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
