import 'package:equatable/equatable.dart';
import 'nutrition_model.dart';

/// A single meal within a meal plan day.
class PlannedMeal extends Equatable {
  final String name;
  final String mealType;    // breakfast, lunch, dinner, snack
  final String description; // e.g. "Grilled chicken breast with quinoa"
  final NutritionData nutrition;
  final String servingSize;
  final List<String> ingredients;

  const PlannedMeal({
    required this.name,
    required this.mealType,
    this.description = '',
    this.nutrition = const NutritionData(),
    this.servingSize = '1 serving',
    this.ingredients = const [],
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'mealType': mealType,
        'description': description,
        'nutrition': nutrition.toJson(),
        'servingSize': servingSize,
        'ingredients': ingredients,
      };

  factory PlannedMeal.fromJson(Map<String, dynamic> json) => PlannedMeal(
        name: json['name'] as String? ?? '',
        mealType: json['mealType'] as String? ?? 'snack',
        description: json['description'] as String? ?? '',
        nutrition: json['nutrition'] != null
            ? NutritionData.fromJson(json['nutrition'] as Map<String, dynamic>)
            : const NutritionData(),
        servingSize: json['servingSize'] as String? ?? '1 serving',
        ingredients: (json['ingredients'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            [],
      );

  @override
  List<Object?> get props =>
      [name, mealType, description, nutrition, servingSize, ingredients];
}

/// A day within a meal plan, holding multiple planned meals.
class MealPlanDay extends Equatable {
  final int dayIndex; // 0 = Monday, 6 = Sunday
  final String dayName;
  final List<PlannedMeal> meals;

  const MealPlanDay({
    required this.dayIndex,
    required this.dayName,
    this.meals = const [],
  });

  NutritionData get totalNutrition =>
      meals.fold(const NutritionData(), (sum, m) => sum + m.nutrition);

  Map<String, dynamic> toJson() => {
        'dayIndex': dayIndex,
        'dayName': dayName,
        'meals': meals.map((m) => m.toJson()).toList(),
      };

  factory MealPlanDay.fromJson(Map<String, dynamic> json) => MealPlanDay(
        dayIndex: json['dayIndex'] as int? ?? 0,
        dayName: json['dayName'] as String? ?? '',
        meals: (json['meals'] as List<dynamic>?)
                ?.map((e) => PlannedMeal.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
      );

  @override
  List<Object?> get props => [dayIndex, dayName, meals];
}

/// A complete weekly meal plan.
class MealPlan extends Equatable {
  final String id;
  final String userId;
  final DateTime weekStart;
  final List<MealPlanDay> days;
  final double targetCalories;
  final String dietaryPreference; // e.g. "balanced", "keto", "vegetarian"
  final DateTime createdAt;

  const MealPlan({
    required this.id,
    required this.userId,
    required this.weekStart,
    this.days = const [],
    this.targetCalories = 2000,
    this.dietaryPreference = 'balanced',
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'weekStart': weekStart.toIso8601String(),
        'days': days.map((d) => d.toJson()).toList(),
        'targetCalories': targetCalories,
        'dietaryPreference': dietaryPreference,
        'createdAt': createdAt.toIso8601String(),
      };

  factory MealPlan.fromJson(Map<String, dynamic> json) => MealPlan(
        id: json['id'] as String? ?? '',
        userId: json['userId'] as String? ?? '',
        weekStart: DateTime.parse(json['weekStart'] as String),
        days: (json['days'] as List<dynamic>?)
                ?.map((e) => MealPlanDay.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
        targetCalories:
            (json['targetCalories'] as num?)?.toDouble() ?? 2000,
        dietaryPreference:
            json['dietaryPreference'] as String? ?? 'balanced',
        createdAt: DateTime.parse(
            json['createdAt'] as String? ?? DateTime.now().toIso8601String()),
      );

  @override
  List<Object?> get props => [
        id,
        userId,
        weekStart,
        days,
        targetCalories,
        dietaryPreference,
        createdAt,
      ];
}
