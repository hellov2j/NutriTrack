import 'package:flutter_test/flutter_test.dart';
import 'package:nutritrack_ai/core/models/nutrition_model.dart';

void main() {
  group('NutritionData', () {
    // ── Construction ──────────────────────────────────────────────
    test('defaults all fields to zero', () {
      const nd = NutritionData();
      expect(nd.calories, 0);
      expect(nd.protein, 0);
      expect(nd.carbs, 0);
      expect(nd.fat, 0);
      expect(nd.fiber, 0);
      expect(nd.sugar, 0);
      expect(nd.vitamins, isEmpty);
      expect(nd.minerals, isEmpty);
    });

    // ── JSON round-trip ───────────────────────────────────────────
    test('toJson / fromJson round-trips correctly', () {
      final original = NutritionData(
        calories: 250,
        protein: 12.5,
        carbs: 30,
        fat: 8.2,
        fiber: 3.1,
        sugar: 6.4,
        vitamins: {'vitaminA': 900, 'vitaminC': 90},
        minerals: {'calcium': 120, 'iron': 2.5},
      );

      final json = original.toJson();
      final restored = NutritionData.fromJson(json);

      expect(restored, equals(original));
    });

    test('fromJson handles missing optional fields gracefully', () {
      final nd = NutritionData.fromJson({'calories': 100});
      expect(nd.calories, 100);
      expect(nd.protein, 0);
      expect(nd.vitamins, isEmpty);
      expect(nd.minerals, isEmpty);
    });

    test('fromJson handles entirely empty map', () {
      final nd = NutritionData.fromJson({});
      expect(nd.calories, 0);
      expect(nd.protein, 0);
    });

    // ── operator + ────────────────────────────────────────────────
    test('operator + sums all scalar fields', () {
      const a = NutritionData(calories: 100, protein: 10, fat: 5);
      const b = NutritionData(calories: 200, protein: 15, fat: 7);
      final sum = a + b;

      expect(sum.calories, 300);
      expect(sum.protein, 25);
      expect(sum.fat, 12);
    });

    test('operator + merges vitamin maps (union of keys)', () {
      final a = NutritionData(vitamins: {'vitaminA': 100, 'vitaminC': 50});
      final b = NutritionData(vitamins: {'vitaminA': 200, 'vitaminD': 10});
      final sum = a + b;

      expect(sum.vitamins['vitaminA'], 300);
      expect(sum.vitamins['vitaminC'], 50);
      expect(sum.vitamins['vitaminD'], 10);
    });

    test('operator + merges mineral maps', () {
      final a = NutritionData(minerals: {'calcium': 100});
      final b = NutritionData(minerals: {'calcium': 200, 'iron': 5});
      final sum = a + b;

      expect(sum.minerals['calcium'], 300);
      expect(sum.minerals['iron'], 5);
    });

    // ── copyWith ──────────────────────────────────────────────────
    test('copyWith overrides selected fields only', () {
      const original = NutritionData(calories: 100, protein: 10);
      final modified = original.copyWith(calories: 200);

      expect(modified.calories, 200);
      expect(modified.protein, 10); // unchanged
    });

    // ── Equatable ─────────────────────────────────────────────────
    test('two identical instances are == via Equatable', () {
      const a = NutritionData(calories: 100, protein: 10);
      const b = NutritionData(calories: 100, protein: 10);
      expect(a, equals(b));
    });

    test('different values are !=', () {
      const a = NutritionData(calories: 100);
      const b = NutritionData(calories: 200);
      expect(a, isNot(equals(b)));
    });
  });
}
