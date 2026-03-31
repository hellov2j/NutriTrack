import 'package:equatable/equatable.dart';
import 'nutrition_model.dart';

enum MealType { breakfast, lunch, dinner, snack }

enum FoodSource { manual, photoAi, textAi, search, barcode }

class FoodLogEntry extends Equatable {
  final String id;
  final String userId;
  final DateTime date;
  final MealType mealType;
  final String foodName;
  final double servingSize;
  final String servingUnit;
  final String? imageUrl;
  final FoodSource source;
  final NutritionData nutrition;
  final DateTime createdAt;

  const FoodLogEntry({
    required this.id,
    required this.userId,
    required this.date,
    required this.mealType,
    required this.foodName,
    required this.servingSize,
    this.servingUnit = 'g',
    this.imageUrl,
    this.source = FoodSource.manual,
    required this.nutrition,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'date': date.toIso8601String(),
        'mealType': mealType.name,
        'foodName': foodName,
        'servingSize': servingSize,
        'servingUnit': servingUnit,
        'imageUrl': imageUrl,
        'source': source.name,
        'nutrition': nutrition.toJson(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory FoodLogEntry.fromJson(Map<String, dynamic> json) => FoodLogEntry(
        id: json['id'] as String,
        userId: json['userId'] as String,
        date: DateTime.parse(json['date'] as String),
        mealType: MealType.values.byName(json['mealType'] as String),
        foodName: json['foodName'] as String,
        servingSize: (json['servingSize'] as num).toDouble(),
        servingUnit: json['servingUnit'] as String? ?? 'g',
        imageUrl: json['imageUrl'] as String?,
        source: FoodSource.values.byName(json['source'] as String? ?? 'manual'),
        nutrition:
            NutritionData.fromJson(json['nutrition'] as Map<String, dynamic>),
        createdAt: DateTime.parse(json['createdAt'] as String),
      );

  FoodLogEntry copyWith({
    MealType? mealType,
    String? foodName,
    double? servingSize,
    String? servingUnit,
    String? imageUrl,
    FoodSource? source,
    NutritionData? nutrition,
  }) =>
      FoodLogEntry(
        id: id,
        userId: userId,
        date: date,
        mealType: mealType ?? this.mealType,
        foodName: foodName ?? this.foodName,
        servingSize: servingSize ?? this.servingSize,
        servingUnit: servingUnit ?? this.servingUnit,
        imageUrl: imageUrl ?? this.imageUrl,
        source: source ?? this.source,
        nutrition: nutrition ?? this.nutrition,
        createdAt: createdAt,
      );

  @override
  List<Object?> get props => [
        id,
        userId,
        date,
        mealType,
        foodName,
        servingSize,
        servingUnit,
        imageUrl,
        source,
        nutrition,
        createdAt,
      ];
}
