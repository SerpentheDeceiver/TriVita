class NutritionData {
  final int caloriesConsumed;
  final int caloriesGoal;
  final Map<String, bool> mealsLogged;
  
  NutritionData({
    required this.caloriesConsumed,
    required this.caloriesGoal,
    required this.mealsLogged,
  });
}
