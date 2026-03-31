import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/food_log_model.dart';
import '../models/nutrition_model.dart';
import 'auth_providers.dart';
import 'service_providers.dart';

// ── Food Log ──────────────────────────────────────────────────────
/// Selected date for the food log view.
/// Auto-disposes so it resets to today when leaving the dashboard tab.
final selectedDateProvider = StateProvider.autoDispose<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
});

/// Stream of food logs for the selected date
final dailyFoodLogsProvider = StreamProvider<List<FoodLogEntry>>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  final date = ref.watch(selectedDateProvider);

  if (userId == null) return const Stream.empty();

  final repo = ref.watch(foodLogRepositoryProvider);
  return repo.watchDay(userId, date);
});

/// Aggregated daily nutrition totals
final dailyNutritionProvider = Provider<NutritionData>((ref) {
  final logs = ref.watch(dailyFoodLogsProvider).valueOrNull ?? [];
  if (logs.isEmpty) return const NutritionData();

  return logs.fold<NutritionData>(
    const NutritionData(),
    (total, entry) => total + entry.nutrition,
  );
});

// ── Goals ─────────────────────────────────────────────────────────
const _calorieKey = 'calorie_goal';
const _defaultCalorieGoal = 2000.0;

/// Daily calorie goal persisted to SharedPreferences.
class CalorieGoalNotifier extends StateNotifier<double> {
  CalorieGoalNotifier() : super(_defaultCalorieGoal) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getDouble(_calorieKey) ?? _defaultCalorieGoal;
  }

  Future<void> setGoal(double goal) async {
    state = goal;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_calorieKey, goal);
  }
}

final calorieGoalProvider =
    StateNotifierProvider<CalorieGoalNotifier, double>(
        (ref) => CalorieGoalNotifier());

/// Macronutrient goals in grams (user-configurable)
final macroGoalsProvider = StateProvider<Map<String, double>>((ref) {
  final calorieGoal = ref.watch(calorieGoalProvider);
  return {
    'protein': calorieGoal * 0.30 / 4, // 30% of cals, 4 cal/g
    'carbs': calorieGoal * 0.45 / 4, // 45% of cals, 4 cal/g
    'fat': calorieGoal * 0.25 / 9, // 25% of cals, 9 cal/g
  };
});

/// Currently selected meal type for adding food
final selectedMealTypeProvider = StateProvider<MealType>(
  (ref) {
    final hour = DateTime.now().hour;
    if (hour < 10) return MealType.breakfast;
    if (hour < 14) return MealType.lunch;
    if (hour < 17) return MealType.snack;
    return MealType.dinner;
  },
);

// ── Weekly Nutrition (for Insights) ───────────────────────────────
final weeklyNutritionProvider = FutureProvider<List<NutritionData>>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return [];

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final weekAgo = today.subtract(const Duration(days: 6));

  final repo = ref.watch(foodLogRepositoryProvider);
  final logs = await repo.fetchRange(
    userId,
    weekAgo,
    today.add(const Duration(days: 1)),
  );

  // Group logs by day
  final Map<int, NutritionData> dailyMap = {};
  for (final entry in logs) {
    final dayIndex = entry.date.difference(weekAgo).inDays;
    final existing = dailyMap[dayIndex] ?? const NutritionData();
    dailyMap[dayIndex] = existing + entry.nutrition;
  }

  // Return 7 days in order
  return List.generate(7, (i) => dailyMap[i] ?? const NutritionData());
});
