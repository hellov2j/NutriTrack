import 'package:equatable/equatable.dart';
import 'nutrition_model.dart';

class DailySummary extends Equatable {
  final String dateKey; // YYYY-MM-DD
  final double totalCalories;
  final double totalProtein;
  final double totalCarbs;
  final double totalFat;
  final Map<String, double> vitaminTotals;
  final Map<String, double> mineralTotals;
  final double goalProgress; // 0.0 - 1.0+

  const DailySummary({
    required this.dateKey,
    this.totalCalories = 0,
    this.totalProtein = 0,
    this.totalCarbs = 0,
    this.totalFat = 0,
    this.vitaminTotals = const {},
    this.mineralTotals = const {},
    this.goalProgress = 0,
  });

  /// Create a summary from a list of nutrition data entries
  factory DailySummary.fromNutritionList({
    required String dateKey,
    required List<NutritionData> entries,
    required double calorieGoal,
  }) {
    final combined = entries.fold<NutritionData>(
      const NutritionData(),
      (sum, entry) => sum + entry,
    );

    return DailySummary(
      dateKey: dateKey,
      totalCalories: combined.calories,
      totalProtein: combined.protein,
      totalCarbs: combined.carbs,
      totalFat: combined.fat,
      vitaminTotals: combined.vitamins,
      mineralTotals: combined.minerals,
      goalProgress: calorieGoal > 0 ? combined.calories / calorieGoal : 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'dateKey': dateKey,
        'totalCalories': totalCalories,
        'totalProtein': totalProtein,
        'totalCarbs': totalCarbs,
        'totalFat': totalFat,
        'vitaminTotals': vitaminTotals,
        'mineralTotals': mineralTotals,
        'goalProgress': goalProgress,
      };

  factory DailySummary.fromJson(Map<String, dynamic> json) => DailySummary(
        dateKey: json['dateKey'] as String,
        totalCalories: (json['totalCalories'] as num?)?.toDouble() ?? 0,
        totalProtein: (json['totalProtein'] as num?)?.toDouble() ?? 0,
        totalCarbs: (json['totalCarbs'] as num?)?.toDouble() ?? 0,
        totalFat: (json['totalFat'] as num?)?.toDouble() ?? 0,
        vitaminTotals:
            (json['vitaminTotals'] as Map<String, dynamic>?)?.map(
                  (k, v) => MapEntry(k, (v as num).toDouble()),
                ) ??
                {},
        mineralTotals:
            (json['mineralTotals'] as Map<String, dynamic>?)?.map(
                  (k, v) => MapEntry(k, (v as num).toDouble()),
                ) ??
                {},
        goalProgress: (json['goalProgress'] as num?)?.toDouble() ?? 0,
      );

  @override
  List<Object?> get props => [
        dateKey,
        totalCalories,
        totalProtein,
        totalCarbs,
        totalFat,
        vitaminTotals,
        mineralTotals,
        goalProgress,
      ];
}
