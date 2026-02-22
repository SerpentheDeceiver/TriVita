import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/dashboard_data.dart';
import '../services/dashboard_service.dart';
import 'user_provider.dart';
import 'package:firebase_auth/firebase_auth.dart';

// Current day provider (for cycling through day1-day7)
final currentDayProvider = StateProvider<String>((ref) => 'day1');

final dashboardProvider = FutureProvider.autoDispose<DashboardData>((ref) async {
  final userProfile = ref.watch(userProfileProvider);
  final currentDay = ref.watch(currentDayProvider);
  
  if (userProfile == null) {
    // Return mock data if no user profile
    return await DashboardService.getDashboard();
  }
  
  // Fetch data from backend API
  final apiService = ref.watch(apiServiceProvider);
  final user = FirebaseAuth.instance.currentUser;
  
  if (user == null) {
    return await DashboardService.getDashboard();
  }
  
  try {
    final analysisData = await apiService.getUserAnalysis(user.uid, day: currentDay);
    return DashboardService.fromApiResponse(analysisData, userProfile);
  } catch (e) {
    return await DashboardService.getDashboard();
  }
});

