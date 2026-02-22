import '../models/dashboard_data.dart';
import '../models/sleep_data.dart';
import '../models/hydration_data.dart';
import '../models/nutrition_data.dart';
import '../models/user_profile.dart';

class DashboardService {
  /// Fetches dashboard data from backend
  /// TODO: Replace with actual FastAPI integration
  static Future<DashboardData> getDashboard() async {
    // Simulate API call
    await Future.delayed(const Duration(seconds: 1));
    
    return DashboardData(
      wellnessScore: 82,
      sleep: SleepData(hours: 6.5, score: 72, quality: 'Fair'),
      hydration: HydrationData(current: 1.8, goal: 2.5, percentage: 72),
      nutrition: NutritionData(
        caloriesConsumed: 1500,
        caloriesGoal: 2000,
        mealsLogged: {'Breakfast': true, 'Lunch': false, 'Dinner': false},
      ),
      insight: 'You slept 6.5h. Try sleeping 30 mins earlier tonight.',
    );
  }
  
  /// Convert API response from backend to DashboardData model
  static DashboardData fromApiResponse(Map<String, dynamic> apiData, UserProfile userProfile) {
    // Extract metrics from API response
    final metrics = apiData['metrics_summary'] ?? {};
    final dailyLogs = apiData['daily_logs'] ?? {};
    final insights = apiData['daily_insights'] ?? [];
    
    // Parse sleep data
    final sleepData = dailyLogs['sleep'] ?? {};
    final sleepHours = (sleepData['hours'] ?? sleepData['sleep_hours'] ?? 0).toDouble();
    final sleepScore = metrics['sleep_score'] ?? 0;
    final sleepQuality = sleepData['quality'] ?? 'Unknown';
    
    // Parse hydration data
    final waterIntake = (dailyLogs['water_intake_ml'] ?? 0).toDouble();
    final waterTarget = (apiData['water_target'] ?? apiData['recommended_water_ml'] ?? 2000).toDouble();
    final hydrationPercentage = waterTarget > 0 
        ? ((waterIntake / waterTarget) * 100).round() 
        : 0;
    
    // Parse nutrition data
    final caloriesConsumed = dailyLogs['total_calories'] ?? 0;
    final caloriesGoal = apiData['calorie_target'] ?? 2000;
    final meals = dailyLogs['meals'] ?? [];
    
    // Determine which meals are logged
    final mealsLogged = <String, bool>{
      'Breakfast': _hasMealType(meals, 'breakfast'),
      'Lunch': _hasMealType(meals, 'lunch'),
      'Dinner': _hasMealType(meals, 'dinner'),
    };
    
    // Get main insight
    final insight = insights.isNotEmpty 
        ? insights[0] 
        : apiData['daily_summary'] ?? 'Keep up the great work!';
    
    // Overall wellness score
    final wellnessScore = metrics['overall_score'] ?? 75;
    
    return DashboardData(
      wellnessScore: wellnessScore,
      sleep: SleepData(
        hours: sleepHours,
        score: sleepScore,
        quality: sleepQuality,
      ),
      hydration: HydrationData(
        current: waterIntake / 1000, // Convert ml to liters
        goal: waterTarget / 1000,
        percentage: hydrationPercentage,
      ),
      nutrition: NutritionData(
        caloriesConsumed: caloriesConsumed,
        caloriesGoal: caloriesGoal,
        mealsLogged: mealsLogged,
      ),
      insight: insight is String ? insight : insight.toString(),
    );
  }
  
  /// Helper method to check if meals list contains a specific meal type
  static bool _hasMealType(List meals, String type) {
    return meals.any((meal) => meal['type']?.toString().toLowerCase() == type.toLowerCase());
  }
}
