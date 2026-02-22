import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/api_service.dart';
import 'user_provider.dart';

// Meal Plan State

class MealPlanState {
  final String selectedDate;
  final Map<String, dynamic>? plan;   // loaded from DB (null = not yet loaded)
  final bool isLoading;
  final String? error;
  final bool isEditing;
  final List<Map<String, dynamic>> editingMeals;  // meals shown in edit mode
  final String editingCuisineType;
  final String? aiSummary;            // summary from last AI generation
  final bool isGenerating;            // AI call in flight

  const MealPlanState({
    required this.selectedDate,
    this.plan,
    this.isLoading = false,
    this.error,
    this.isEditing = false,
    this.editingMeals = const [],
    this.editingCuisineType = 'international',
    this.aiSummary,
    this.isGenerating = false,
  });

  bool get hasPlan => plan != null && (plan!['exists'] as bool? ?? false);

  MealPlanState copyWith({
    String? selectedDate,
    Map<String, dynamic>? plan,
    bool clearPlan = false,
    bool? isLoading,
    String? error,
    bool clearError = false,
    bool? isEditing,
    List<Map<String, dynamic>>? editingMeals,
    String? editingCuisineType,
    String? aiSummary,
    bool? isGenerating,
  }) {
    return MealPlanState(
      selectedDate:        selectedDate         ?? this.selectedDate,
      plan:                clearPlan ? null : (plan ?? this.plan),
      isLoading:           isLoading            ?? this.isLoading,
      error:               clearError ? null : (error ?? this.error),
      isEditing:           isEditing            ?? this.isEditing,
      editingMeals:        editingMeals         ?? this.editingMeals,
      editingCuisineType:  editingCuisineType   ?? this.editingCuisineType,
      aiSummary:           aiSummary            ?? this.aiSummary,
      isGenerating:        isGenerating         ?? this.isGenerating,
    );
  }
}

// Meal Plan Notifier

class MealPlanNotifier extends StateNotifier<MealPlanState> {
  final HealthApiService _api;
  static const _tag = '🍽️ [MealPlan]';

  MealPlanNotifier(this._api)
      : super(MealPlanState(selectedDate: _todayStr()));

  static String _todayStr() => DateTime.now().toIso8601String().substring(0, 10);

  /// Change selected date and fetch the saved plan for it.
  Future<void> selectDate(String date) async {
    state = state.copyWith(selectedDate: date, clearPlan: true, clearError: true);
    await fetchPlan(date);
  }

  /// Fetch the saved plan for [date] from the backend.
  Future<void> fetchPlan(String date) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final result = await _api.getSavedMealPlan(date);
      state = state.copyWith(plan: result, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  /// Enter edit mode — pre-populate editingMeals from existing plan or empty.
  void startEdit() {
    final meals = state.hasPlan
        ? List<Map<String, dynamic>>.from(
            (state.plan!['meals'] as List<dynamic>? ?? [])
                .map((m) => Map<String, dynamic>.from(m as Map)),
          )
        : _emptyMeals();
    final cuisine = state.hasPlan
        ? (state.plan!['cuisine_type'] as String? ?? 'international')
        : 'international';
    state = state.copyWith(
      isEditing: true,
      editingMeals: meals,
      editingCuisineType: cuisine,
    );
  }

  /// Cancel edit mode and discard draft.
  void cancelEdit() {
    state = state.copyWith(isEditing: false, editingMeals: []);
  }

  /// Update a field in editingMeals[index].
  void updateEditingMeal(int index, String field, dynamic value) {
    final updated = List<Map<String, dynamic>>.from(state.editingMeals);
    updated[index] = {...updated[index], field: value};
    state = state.copyWith(editingMeals: updated);
  }

  /// Set cuisine type in edit mode.
  void setEditingCuisineType(String cuisineType) {
    state = state.copyWith(editingCuisineType: cuisineType);
  }

  /// Call AI to generate a full-day plan and load it into editingMeals.
  Future<void> generateAi(String cuisineType) async {
    state = state.copyWith(isGenerating: true, editingCuisineType: cuisineType);
    try {
      final result = await _api.generateAiMealPlan(cuisineType);
      final meals = List<Map<String, dynamic>>.from(
        (result['meals'] as List<dynamic>? ?? [])
            .map((m) => Map<String, dynamic>.from(m as Map)),
      );
      final summary = result['daily_summary'] as String? ?? '';
      state = state.copyWith(
        isGenerating: false,
        editingMeals: meals,
        aiSummary: summary,
        editingCuisineType: cuisineType,
      );
    } catch (e) {
      state = state.copyWith(isGenerating: false, error: e.toString());
    }
  }

  /// Save editingMeals to the backend DB and refresh.
  Future<void> savePlan() async {
    if (state.editingMeals.isEmpty) return;
    state = state.copyWith(isLoading: true);
    try {
      await _api.saveMealPlan({
        'date':          state.selectedDate,
        'cuisine_type':  state.editingCuisineType,
        'meals':         state.editingMeals,
        'daily_summary': state.aiSummary ?? '',
      });
      final fresh = await _api.getSavedMealPlan(state.selectedDate);
      state = state.copyWith(
        plan: fresh,
        isLoading: false,
        isEditing: false,
        editingMeals: [],
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  // Default 6-slot empty meals scaffold
  static List<Map<String, dynamic>> _emptyMeals() => [
    {'meal_type': 'breakfast',       'meal_name': '', 'description': '', 'calories': 0, 'protein_g': 0, 'carbs_g': 0, 'fat_g': 0},
    {'meal_type': 'mid_morning',     'meal_name': '', 'description': '', 'calories': 0, 'protein_g': 0, 'carbs_g': 0, 'fat_g': 0},
    {'meal_type': 'lunch',           'meal_name': '', 'description': '', 'calories': 0, 'protein_g': 0, 'carbs_g': 0, 'fat_g': 0},
    {'meal_type': 'afternoon_break', 'meal_name': '', 'description': '', 'calories': 0, 'protein_g': 0, 'carbs_g': 0, 'fat_g': 0},
    {'meal_type': 'dinner',          'meal_name': '', 'description': '', 'calories': 0, 'protein_g': 0, 'carbs_g': 0, 'fat_g': 0},
    {'meal_type': 'post_dinner',     'meal_name': '', 'description': '', 'calories': 0, 'protein_g': 0, 'carbs_g': 0, 'fat_g': 0},
  ];
}

// Meal Plan Provider
final mealPlanProvider =
    StateNotifierProvider<MealPlanNotifier, MealPlanState>((ref) {
  final api = ref.watch(apiServiceProvider);
  return MealPlanNotifier(api);
});
