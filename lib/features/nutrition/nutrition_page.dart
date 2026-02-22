import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'meal_planner_page.dart';
import '../progress/nutrition_analysis_page.dart';
import '../../providers/daily_log_provider.dart';
import '../../providers/meal_plan_provider.dart';
import '../../providers/user_provider.dart';

class NutritionPage extends ConsumerStatefulWidget {
  const NutritionPage({super.key});

  @override
  ConsumerState<NutritionPage> createState() => _NutritionPageState();
}

class _NutritionPageState extends ConsumerState<NutritionPage> {
  // 6 meals with names, times, calories, icons — all start unlogged
  final List<Map<String, dynamic>> _meals = [
    {'key': 'Breakfast',       'mealKey': 'breakfast',       'time': '8:00 AM',  'cal': 400, 'icon': Icons.free_breakfast_rounded,  'logged': false, 'loggedTime': ''},
    {'key': 'Mid Morning',     'mealKey': 'mid_morning',     'time': '10:30 AM', 'cal': 180, 'icon': Icons.apple_rounded,            'logged': false, 'loggedTime': ''},
    {'key': 'Lunch',           'mealKey': 'lunch',           'time': '1:00 PM',  'cal': 550, 'icon': Icons.lunch_dining_rounded,     'logged': false, 'loggedTime': ''},
    {'key': 'Afternoon Break', 'mealKey': 'afternoon_break', 'time': '4:00 PM',  'cal': 160, 'icon': Icons.cookie_rounded,           'logged': false, 'loggedTime': ''},
    {'key': 'Dinner',          'mealKey': 'dinner',          'time': '7:30 PM',  'cal': 480, 'icon': Icons.dinner_dining_rounded,    'logged': false, 'loggedTime': ''},
    {'key': 'Post Dinner',     'mealKey': 'post_dinner',     'time': '9:00 PM',  'cal': 90,  'icon': Icons.local_cafe_rounded,       'logged': false, 'loggedTime': ''},
  ];

  /// The calendar date this page was last active for. Used to detect midnight crossover.
  String _pageDate = '';

  static String _today() => DateTime.now().toIso8601String().substring(0, 10);

  @override
  void initState() {
    super.initState();
    _pageDate = _today();
    Future.microtask(() async {
      await ref.read(dailyLogProvider.notifier).fetchToday();
      _resetIfNewDay();
      _restoreLoggedMeals();
      await _fetchTodayMealPlan();
    });
  }

  /// If the calendar day has changed, reset all meals to unlogged.
  void _resetIfNewDay() {
    final today = _today();
    if (_pageDate != today) {
      setState(() {
        _pageDate = today;
        for (int i = 0; i < _meals.length; i++) {
          _meals[i]['logged'] = false;
        }
      });
    }
  }

  /// Cross-reference backend nutrition entries to restore meal logged states
  void _restoreLoggedMeals() {
    final log = ref.read(dailyLogProvider).valueOrNull;
    if (log == null) return;
    final entries   = log.nutrition?.entries ?? [];
    final loggedMap = {for (final e in entries) e.mealType: e.loggedTime};
    setState(() {
      for (int i = 0; i < _meals.length; i++) {
        final key      = _meals[i]['mealKey'] as String;
        final isLogged = loggedMap.containsKey(key);
        _meals[i]['logged']     = isLogged;
        _meals[i]['loggedTime'] = isLogged ? (loggedMap[key] ?? '') : '';
      }
    });
  }

  // Today's saved meal plan (fetched from DB; null = not loaded or not exists)
  List<Map<String, dynamic>>? _todaysMealPlanMeals;
  String _mealPlanSummary = '';

  /// Fetch today's meal plan from DB and update this page's state.
  Future<void> _fetchTodayMealPlan() async {
    final today = _today();
    final notifier = ref.read(mealPlanProvider.notifier);
    await notifier.fetchPlan(today);
    final mps = ref.read(mealPlanProvider);
    if (!mounted) return;
    if (mps.hasPlan) {
      final meals = List<Map<String, dynamic>>.from(
        (mps.plan!['meals'] as List<dynamic>? ?? [])
            .map((m) => Map<String, dynamic>.from(m as Map)),
      );
      final summary = mps.plan!['daily_summary'] as String? ?? '';
      setState(() {
        _todaysMealPlanMeals = meals;
        _mealPlanSummary = summary;
        _applyPlanCalories(meals);
      });
    }
  }

  /// Update the calorie values in _meals to match the saved plan.
  void _applyPlanCalories(List<Map<String, dynamic>> planMeals) {
    final bySlot = {for (final m in planMeals) m['meal_type'] as String: m};
    for (int i = 0; i < _meals.length; i++) {
      final key = _meals[i]['mealKey'] as String;
      if (bySlot.containsKey(key)) {
        final planCal = (bySlot[key]!['calories'] as num?)?.toInt();
        if (planCal != null && planCal > 0) {
          _meals[i]['cal'] = planCal;
        }
      }
    }
  }

  void _toggleMeal(int index) {
    final meal      = _meals[index];
    final wasLogged = meal['logged'] as bool;
    final now       = TimeOfDay.now();
    final hour      = now.hourOfPeriod == 0 ? 12 : now.hourOfPeriod;
    final minute    = now.minute.toString().padLeft(2, '0');
    final period    = now.period == DayPeriod.am ? 'AM' : 'PM';
    final timeStr   = '$hour:$minute $period';
    setState(() {
      _meals[index]['logged']     = !wasLogged;
      _meals[index]['loggedTime'] = wasLogged ? '' : timeStr;
    });
    if (!wasLogged) {
      // persist to backend — provider will refresh totals
      _logMealToBackend(meal);
    }
    // Note: un-logging is a local UI-only toggle since backend doesn't support delete
  }

  void _logMealToBackend(Map<String, dynamic> meal) {
    final mealKey  = meal['mealKey'] as String;
    final mealTime = meal['time'] as String;
    final mealCal  = (meal['cal'] as int).toDouble();

    ref.read(dailyLogProvider.notifier).logNutrition(
      mealType:      mealKey,
      estimatedTime: mealTime,
      items:         [
        {
          'name':    meal['key'] as String,
          'cal':     mealCal,
          'protein': 0.0,
          'carbs':   0.0,
          'fat':     0.0,
        },
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    // ── Real data from providers ──────────────────────────────────────────
    final profile  = ref.watch(userProfileProvider);
    final int calorieGoal = profile?.targets.calorieTarget ?? 2000;

    final logState = ref.watch(dailyLogProvider);
    final todayLog = logState.valueOrNull;
    final int caloriesConsumed = todayLog?.nutrition?.totals.calories.toInt() ?? 0;

    final double progress = (caloriesConsumed / calorieGoal).clamp(0.0, 1.0);
    final int percent = (progress * 100).round();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, color: Color(0xFF1E293B)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Today's Nutrition",
          style: GoogleFonts.poppins(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF1E293B),
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Calories Overview Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFEF4444), Color(0xFFFF6B6B)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFEF4444).withValues(alpha: 0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.local_fire_department_rounded,
                          color: Colors.white, size: 24),
                      const SizedBox(width: 8),
                      Text(
                        'Calories Today',
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          color: Colors.white.withValues(alpha: 0.9),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '$caloriesConsumed',
                        style: GoogleFonts.poppins(
                          fontSize: 48,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          height: 1,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8, left: 4),
                        child: Text(
                          '/ $calorieGoal kcal',
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            color: Colors.white.withValues(alpha: 0.8),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progress,
                      backgroundColor: Colors.white.withValues(alpha: 0.3),
                      valueColor:
                          const AlwaysStoppedAnimation<Color>(Colors.white),
                      minHeight: 10,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$percent% of daily goal',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            // Meal Log Section
            _sectionHeader(Icons.restaurant_menu_rounded, 'Daily Meal Log', const Color(0xFFEF4444)),
            const SizedBox(height: 14),

            ...List.generate(_meals.length, (index) {
              final meal = _meals[index];
              final logged = meal['logged'] as bool;
              final mealKey = meal['key'] as String;
              final mealTime = meal['time'] as String;
              final mealLoggedTime = meal['loggedTime'] as String? ?? '';
              final mealCal = meal['cal'] as int;
              final mealIcon = meal['icon'] as IconData;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: logged
                              ? const Color(0xFFEF4444).withValues(alpha: 0.1)
                              : const Color(0xFFF1F5F9),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(mealIcon,
                            color: logged ? const Color(0xFFEF4444) : const Color(0xFF94A3B8),
                            size: 22),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(mealKey,
                                style: GoogleFonts.poppins(
                                    fontSize: 15, fontWeight: FontWeight.w600, color: const Color(0xFF1E293B))),
                            const SizedBox(height: 2),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.access_time_rounded, size: 12, color: Color(0xFF94A3B8)),
                                    const SizedBox(width: 3),
                                    Text(mealTime,
                                        style: GoogleFonts.poppins(fontSize: 11, color: const Color(0xFF94A3B8))),
                                    const SizedBox(width: 8),
                                    Text('· $mealCal kcal',
                                        style: GoogleFonts.poppins(fontSize: 11, color: const Color(0xFF94A3B8))),
                                  ],
                                ),
                                if (mealLoggedTime.isNotEmpty)
                                  Row(
                                    children: [
                                      const Icon(Icons.check_circle_rounded, size: 12, color: Color(0xFF22C55E)),
                                      const SizedBox(width: 3),
                                      Text(
                                        'Logged $mealLoggedTime',
                                        style: GoogleFonts.poppins(
                                          fontSize: 11,
                                          color: const Color(0xFF22C55E),
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: logged ? const Color(0xFFDCFCE7) : const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          logged ? 'Logged' : 'Pending',
                          style: GoogleFonts.poppins(
                              fontSize: 10, fontWeight: FontWeight.w600,
                              color: logged ? const Color(0xFF16A34A) : const Color(0xFFD97706)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => _toggleMeal(index),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: logged ? const Color(0xFFF1F5F9) : const Color(0xFFEF4444),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            logged ? 'Undo' : 'Log',
                            style: GoogleFonts.poppins(
                                fontSize: 12, fontWeight: FontWeight.w600,
                                color: logged ? const Color(0xFF64748B) : Colors.white),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),

            const SizedBox(height: 28),

            // Meal Plan Section
            _sectionHeader(Icons.menu_book_rounded, "Today's Meal Plan", const Color(0xFFEF4444)),
            const SizedBox(height: 14),

            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  if (_todaysMealPlanMeals == null || _todaysMealPlanMeals!.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Center(
                        child: Column(
                          children: [
                            const Icon(Icons.restaurant_menu_rounded,
                                color: Color(0xFFCBD5E1), size: 40),
                            const SizedBox(height: 8),
                            Text('No meal plan for today',
                                style: GoogleFonts.poppins(
                                    fontSize: 13, color: const Color(0xFF94A3B8))),
                            const SizedBox(height: 4),
                            Text('Create one in Meal Planner',
                                style: GoogleFonts.poppins(
                                    fontSize: 12, color: const Color(0xFFCBD5E1))),
                          ],
                        ),
                      ),
                    )
                  else
                    ..._todaysMealPlanMeals!.map((item) {
                      final name    = item['meal_name']  as String? ?? '--';
                      final mealLbl = _slotLabel(item['meal_type'] as String? ?? '');
                      final cal     = (item['calories']  as num?)?.toInt() ?? 0;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFEDED),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.set_meal_rounded,
                                  color: Color(0xFFEF4444), size: 18),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(name,
                                      style: GoogleFonts.poppins(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: const Color(0xFF1E293B))),
                                  Text(mealLbl,
                                      style: GoogleFonts.poppins(
                                          fontSize: 12,
                                          color: const Color(0xFF94A3B8))),
                                ],
                              ),
                            ),
                            Text('$cal kcal',
                                style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFFEF4444))),
                          ],
                        ),
                      );
                    }),
                  const Divider(height: 8),
                  const SizedBox(height: 12),
                  // View Meal Planner button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const MealPlannerPage())),
                      icon: const Icon(Icons.menu_book_rounded, size: 18),
                      label: Text('View Meal Planner',
                          style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFEF4444),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // View Health Analytics button
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const NutritionAnalysisPage())),
                icon: const Icon(Icons.analytics_rounded, size: 18),
                label: Text('View Health Analytics',
                    style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF0EA5A4),
                  side: const BorderSide(color: Color(0xFF0EA5A4), width: 1.5),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),


          ],
        ),
      ),
    );
  }

  String _slotLabel(String mealType) {
    const labels = {
      'breakfast':       'Breakfast',
      'mid_morning':     'Mid Morning',
      'lunch':           'Lunch',
      'afternoon_break': 'Afternoon Break',
      'dinner':          'Dinner',
      'post_dinner':     'Post Dinner',
    };
    return labels[mealType] ?? mealType;
  }

  Widget _sectionHeader(IconData icon, String title, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF1E293B),
          ),
        ),
      ],
    );
  }
}
