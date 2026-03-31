import 'package:equatable/equatable.dart';

class NutritionData extends Equatable {
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final double fiber;
  final double sugar;
  final Map<String, double> vitamins;
  final Map<String, double> minerals;

  const NutritionData({
    this.calories = 0,
    this.protein = 0,
    this.carbs = 0,
    this.fat = 0,
    this.fiber = 0,
    this.sugar = 0,
    this.vitamins = const {},
    this.minerals = const {},
  });

  /// Default vitamin keys with zero values
  static const Map<String, double> defaultVitamins = {
    'vitaminA': 0, // mcg
    'vitaminC': 0, // mg
    'vitaminD': 0, // mcg
    'vitaminE': 0, // mg
    'vitaminK': 0, // mcg
    'vitaminB1': 0, // mg (thiamine)
    'vitaminB2': 0, // mg (riboflavin)
    'vitaminB3': 0, // mg (niacin)
    'vitaminB6': 0, // mg
    'vitaminB12': 0, // mcg
    'folate': 0, // mcg
  };

  /// Default mineral keys with zero values
  static const Map<String, double> defaultMinerals = {
    'calcium': 0, // mg
    'iron': 0, // mg
    'magnesium': 0, // mg
    'potassium': 0, // mg
    'sodium': 0, // mg
    'zinc': 0, // mg
    'phosphorus': 0, // mg
    'selenium': 0, // mcg
  };

  /// Recommended Daily Allowances (adult averages)
  static const Map<String, double> rdaVitamins = {
    'vitaminA': 900,
    'vitaminC': 90,
    'vitaminD': 20,
    'vitaminE': 15,
    'vitaminK': 120,
    'vitaminB1': 1.2,
    'vitaminB2': 1.3,
    'vitaminB3': 16,
    'vitaminB6': 1.7,
    'vitaminB12': 2.4,
    'folate': 400,
  };

  static const Map<String, double> rdaMinerals = {
    'calcium': 1000,
    'iron': 18,
    'magnesium': 420,
    'potassium': 2600,
    'sodium': 2300,
    'zinc': 11,
    'phosphorus': 700,
    'selenium': 55,
  };

  NutritionData copyWith({
    double? calories,
    double? protein,
    double? carbs,
    double? fat,
    double? fiber,
    double? sugar,
    Map<String, double>? vitamins,
    Map<String, double>? minerals,
  }) =>
      NutritionData(
        calories: calories ?? this.calories,
        protein: protein ?? this.protein,
        carbs: carbs ?? this.carbs,
        fat: fat ?? this.fat,
        fiber: fiber ?? this.fiber,
        sugar: sugar ?? this.sugar,
        vitamins: vitamins ?? this.vitamins,
        minerals: minerals ?? this.minerals,
      );

  NutritionData operator +(NutritionData other) {
    final combinedVitamins = <String, double>{};
    final allVitaminKeys = {...vitamins.keys, ...other.vitamins.keys};
    for (final key in allVitaminKeys) {
      combinedVitamins[key] =
          (vitamins[key] ?? 0) + (other.vitamins[key] ?? 0);
    }

    final combinedMinerals = <String, double>{};
    final allMineralKeys = {...minerals.keys, ...other.minerals.keys};
    for (final key in allMineralKeys) {
      combinedMinerals[key] =
          (minerals[key] ?? 0) + (other.minerals[key] ?? 0);
    }

    return NutritionData(
      calories: calories + other.calories,
      protein: protein + other.protein,
      carbs: carbs + other.carbs,
      fat: fat + other.fat,
      fiber: fiber + other.fiber,
      sugar: sugar + other.sugar,
      vitamins: combinedVitamins,
      minerals: combinedMinerals,
    );
  }

  Map<String, dynamic> toJson() => {
        'calories': calories,
        'protein': protein,
        'carbs': carbs,
        'fat': fat,
        'fiber': fiber,
        'sugar': sugar,
        'vitamins': vitamins,
        'minerals': minerals,
      };

  factory NutritionData.fromJson(Map<String, dynamic> json) => NutritionData(
        calories: (json['calories'] as num?)?.toDouble() ?? 0,
        protein: (json['protein'] as num?)?.toDouble() ?? 0,
        carbs: (json['carbs'] as num?)?.toDouble() ?? 0,
        fat: (json['fat'] as num?)?.toDouble() ?? 0,
        fiber: (json['fiber'] as num?)?.toDouble() ?? 0,
        sugar: (json['sugar'] as num?)?.toDouble() ?? 0,
        vitamins: (json['vitamins'] as Map<String, dynamic>?)?.map(
              (k, v) => MapEntry(k, (v as num).toDouble()),
            ) ??
            {},
        minerals: (json['minerals'] as Map<String, dynamic>?)?.map(
              (k, v) => MapEntry(k, (v as num).toDouble()),
            ) ??
            {},
      );

  @override
  List<Object?> get props =>
      [calories, protein, carbs, fat, fiber, sugar, vitamins, minerals];
}
