import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/food_log_model.dart';
import '../models/nutrition_model.dart';

/// Looks up food products by barcode using the OpenFoodFacts API.
class BarcodeService {
  static const _baseUrl = 'https://world.openfoodfacts.org/api/v2/product';

  final http.Client _client;

  BarcodeService({http.Client? client}) : _client = client ?? http.Client();

  /// Look up a barcode and return a pre-filled [FoodLogEntry].
  /// Throws if the product is not found or has no nutrition data.
  Future<FoodLogEntry> lookupBarcode(String barcode) async {
    final uri = Uri.parse('$_baseUrl/$barcode.json');
    final response = await _client.get(
      uri,
      headers: {'User-Agent': 'NutriTrackAI/1.0 (Flutter)'},
    );

    if (response.statusCode != 200) {
      throw Exception('Network error: ${response.statusCode}');
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final status = body['status'] as int?;
    if (status != 1) {
      throw Exception('Product not found for barcode: $barcode');
    }

    final product = body['product'] as Map<String, dynamic>;
    final nutriments = product['nutriments'] as Map<String, dynamic>? ?? {};

    final productName =
        product['product_name'] as String? ??
        product['product_name_en'] as String? ??
        'Unknown Product';

    final brand = product['brands'] as String?;
    final displayName = brand != null && brand.isNotEmpty
        ? '$productName ($brand)'
        : productName;

    final servingSize = product['serving_size'] as String?;
    final servingMatch = RegExp(
      r'([\d.]+)\s*(.*)',
    ).firstMatch(servingSize ?? '100 g');
    final servingSizeNum =
        double.tryParse(servingMatch?.group(1) ?? '100') ?? 100;
    final servingUnit = (servingMatch?.group(2) ?? 'g').trim();

    // Prefer per-serving values, fall back to per-100g
    double n(String key) {
      final perServing = nutriments['${key}_serving'];
      if (perServing != null) return (perServing as num).toDouble();
      final per100 = nutriments['${key}_100g'];
      if (per100 != null) return (per100 as num).toDouble();
      return 0;
    }

    String? unit(String key) => nutriments['${key}_unit'] as String?;

    final now = DateTime.now();
    return FoodLogEntry(
      id: '',
      userId: '',
      date: now,
      mealType: MealType.snack,
      foodName: displayName,
      servingSize: servingSizeNum,
      servingUnit: servingUnit.isEmpty ? 'g' : servingUnit,
      source: FoodSource.barcode,
      nutrition: NutritionData(
        calories: n('energy-kcal'),
        protein: n('proteins'),
        carbs: n('carbohydrates'),
        fat: n('fat'),
        fiber: n('fiber'),
        sugar: n('sugars'),
        vitamins: {
          'vitaminA': _toMcg(n('vitamin-a'), unit('vitamin-a')),
          'vitaminC': _toMg(n('vitamin-c'), unit('vitamin-c')),
          'vitaminD': _toMcg(n('vitamin-d'), unit('vitamin-d')),
        },
        minerals: {
          'calcium': _toMg(n('calcium'), unit('calcium')),
          'iron': _toMg(n('iron'), unit('iron')),
          'potassium': _toMg(n('potassium'), unit('potassium')),
          'sodium': _toMg(n('sodium'), unit('sodium')),
        },
      ),
      createdAt: now,
    );
  }

  /// Convert a value to micrograms based on the source unit.
  /// OpenFoodFacts may report vitamins in g, mg, or µg.
  static double _toMcg(double value, String? unit) {
    if (value == 0) return 0;
    switch (unit?.toLowerCase()) {
      case 'g':
        return value * 1e6;
      case 'mg':
        return value * 1e3;
      case 'µg':
      case 'mcg':
      case null:
        // µg is the most common unit for fat-soluble vitamins; default to it
        return value;
      default:
        return value;
    }
  }

  /// Convert a value to milligrams based on the source unit.
  /// OpenFoodFacts may report minerals in g, mg, or µg.
  static double _toMg(double value, String? unit) {
    if (value == 0) return 0;
    switch (unit?.toLowerCase()) {
      case 'g':
        return value * 1e3;
      case 'µg':
      case 'mcg':
        return value / 1e3;
      case 'mg':
      case null:
        // mg is the most common unit for minerals and water-soluble vitamins
        return value;
      default:
        return value;
    }
  }
}
