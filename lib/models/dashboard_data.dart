import 'sleep_data.dart';
import 'hydration_data.dart';
import 'nutrition_data.dart';

class DashboardData {
  final int wellnessScore;
  final SleepData sleep;
  final HydrationData hydration;
  final NutritionData nutrition;
  final String insight;
  
  DashboardData({
    required this.wellnessScore,
    required this.sleep,
    required this.hydration,
    required this.nutrition,
    required this.insight,
  });
}
