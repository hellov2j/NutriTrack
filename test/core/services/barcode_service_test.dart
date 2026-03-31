import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nutritrack_ai/core/services/barcode_service.dart';
import 'package:nutritrack_ai/core/models/food_log_model.dart';

/// Helper – build a mock OpenFoodFacts JSON response.
Map<String, dynamic> _buildResponse({
  int status = 1,
  String productName = 'Test Food',
  String? brands,
  String? servingSize,
  Map<String, dynamic> nutriments = const {},
}) {
  return {
    'status': status,
    'product': {
      'product_name': productName,
      if (brands != null) 'brands': brands,
      if (servingSize != null) 'serving_size': servingSize,
      'nutriments': nutriments,
    },
  };
}

void main() {
  group('BarcodeService', () {
    // ── Success path ──────────────────────────────────────────────
    test('returns FoodLogEntry with correct basic fields', () async {
      final client = MockClient((req) async => http.Response(
            jsonEncode(_buildResponse(
              productName: 'Oat Milk',
              brands: 'Oatly',
              servingSize: '250 ml',
              nutriments: {
                'energy-kcal_serving': 120,
                'proteins_serving': 3,
                'carbohydrates_serving': 16,
                'fat_serving': 5,
                'fiber_serving': 1.5,
                'sugars_serving': 7,
              },
            )),
            200,
          ));

      final service = BarcodeService(client: client);
      final entry = await service.lookupBarcode('1234567890');

      expect(entry.foodName, 'Oat Milk (Oatly)');
      expect(entry.servingSize, 250);
      expect(entry.servingUnit, 'ml');
      expect(entry.source, FoodSource.barcode);
      expect(entry.nutrition.calories, 120);
      expect(entry.nutrition.protein, 3);
      expect(entry.nutrition.carbs, 16);
      expect(entry.nutrition.fat, 5);
      expect(entry.nutrition.fiber, 1.5);
      expect(entry.nutrition.sugar, 7);
    });

    test('uses product name without brand when brand is empty', () async {
      final client = MockClient((req) async => http.Response(
            jsonEncode(_buildResponse(productName: 'Plain Product')),
            200,
          ));

      final entry =
          await BarcodeService(client: client).lookupBarcode('111');
      expect(entry.foodName, 'Plain Product');
    });

    // ── Unit conversion: vitamins to mcg ──────────────────────────
    test('vitamin A in µg passes through unchanged', () async {
      final client = MockClient((req) async => http.Response(
            jsonEncode(_buildResponse(nutriments: {
              'vitamin-a_100g': 800,
              'vitamin-a_unit': 'µg',
            })),
            200,
          ));

      final entry =
          await BarcodeService(client: client).lookupBarcode('111');
      expect(entry.nutrition.vitamins['vitaminA'], 800);
    });

    test('vitamin A in mg is converted to mcg (* 1e3)', () async {
      final client = MockClient((req) async => http.Response(
            jsonEncode(_buildResponse(nutriments: {
              'vitamin-a_100g': 0.8,
              'vitamin-a_unit': 'mg',
            })),
            200,
          ));

      final entry =
          await BarcodeService(client: client).lookupBarcode('111');
      expect(entry.nutrition.vitamins['vitaminA'], 800);
    });

    test('vitamin A in g is converted to mcg (* 1e6)', () async {
      final client = MockClient((req) async => http.Response(
            jsonEncode(_buildResponse(nutriments: {
              'vitamin-a_100g': 0.0008,
              'vitamin-a_unit': 'g',
            })),
            200,
          ));

      final entry =
          await BarcodeService(client: client).lookupBarcode('111');
      expect(entry.nutrition.vitamins['vitaminA'], 800);
    });

    test('vitamin with null unit defaults to mcg (no conversion)', () async {
      final client = MockClient((req) async => http.Response(
            jsonEncode(_buildResponse(nutriments: {
              'vitamin-d_100g': 15,
            })),
            200,
          ));

      final entry =
          await BarcodeService(client: client).lookupBarcode('111');
      expect(entry.nutrition.vitamins['vitaminD'], 15);
    });

    // ── Unit conversion: minerals to mg ───────────────────────────
    test('calcium in mg passes through unchanged', () async {
      final client = MockClient((req) async => http.Response(
            jsonEncode(_buildResponse(nutriments: {
              'calcium_100g': 120,
              'calcium_unit': 'mg',
            })),
            200,
          ));

      final entry =
          await BarcodeService(client: client).lookupBarcode('111');
      expect(entry.nutrition.minerals['calcium'], 120);
    });

    test('iron in g is converted to mg (* 1e3)', () async {
      final client = MockClient((req) async => http.Response(
            jsonEncode(_buildResponse(nutriments: {
              'iron_100g': 0.0025,
              'iron_unit': 'g',
            })),
            200,
          ));

      final entry =
          await BarcodeService(client: client).lookupBarcode('111');
      expect(entry.nutrition.minerals['iron'], 2.5);
    });

    test('mineral with null unit defaults to mg (no conversion)', () async {
      final client = MockClient((req) async => http.Response(
            jsonEncode(_buildResponse(nutriments: {
              'sodium_100g': 500,
            })),
            200,
          ));

      final entry =
          await BarcodeService(client: client).lookupBarcode('111');
      expect(entry.nutrition.minerals['sodium'], 500);
    });

    // ── Vitamin C uses _toMg ──────────────────────────────────────
    test('vitamin C in mg passes through unchanged', () async {
      final client = MockClient((req) async => http.Response(
            jsonEncode(_buildResponse(nutriments: {
              'vitamin-c_100g': 60,
              'vitamin-c_unit': 'mg',
            })),
            200,
          ));

      final entry =
          await BarcodeService(client: client).lookupBarcode('111');
      expect(entry.nutrition.vitamins['vitaminC'], 60);
    });

    // ── Error handling ────────────────────────────────────────────
    test('throws on non-200 HTTP status', () async {
      final client = MockClient(
          (req) async => http.Response('Server Error', 500));

      expect(
        () => BarcodeService(client: client).lookupBarcode('111'),
        throwsA(isA<Exception>().having(
          (e) => e.toString(),
          'message',
          contains('Network error: 500'),
        )),
      );
    });

    test('throws when product not found (status != 1)', () async {
      final client = MockClient((req) async => http.Response(
            jsonEncode(_buildResponse(status: 0)),
            200,
          ));

      expect(
        () => BarcodeService(client: client).lookupBarcode('999'),
        throwsA(isA<Exception>().having(
          (e) => e.toString(),
          'message',
          contains('Product not found'),
        )),
      );
    });

    // ── Zero values stay zero ─────────────────────────────────────
    test('zero nutrient values are not converted', () async {
      final client = MockClient((req) async => http.Response(
            jsonEncode(_buildResponse(nutriments: {
              'vitamin-a_100g': 0,
              'vitamin-a_unit': 'g',
              'calcium_100g': 0,
              'calcium_unit': 'g',
            })),
            200,
          ));

      final entry =
          await BarcodeService(client: client).lookupBarcode('111');
      expect(entry.nutrition.vitamins['vitaminA'], 0);
      expect(entry.nutrition.minerals['calcium'], 0);
    });
  });
}
