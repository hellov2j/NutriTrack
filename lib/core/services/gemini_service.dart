import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../models/nutrition_model.dart';
import '../models/food_log_model.dart';
import '../models/meal_plan_model.dart';

/// Service wrapping the Google Gemini API for food analysis and chat.
class GeminiService {
  final String _apiKey;
  late final GenerativeModel _visionModel;
  late final GenerativeModel _textModel;

  GeminiService({required String apiKey}) : _apiKey = apiKey {
    _visionModel = GenerativeModel(
      model: 'gemini-2.0-flash',
      apiKey: apiKey,
      generationConfig: GenerationConfig(
        temperature: 0.3,
        topP: 0.8,
        maxOutputTokens: 2048,
        responseMimeType: 'application/json',
      ),
    );

    _textModel = GenerativeModel(
      model: 'gemini-2.0-flash',
      apiKey: apiKey,
      generationConfig: GenerationConfig(
        temperature: 0.4,
        topP: 0.9,
        maxOutputTokens: 2048,
        responseMimeType: 'application/json',
      ),
    );
  }

  // ── Photo Analysis ──────────────────────────────────────────────
  /// Analyze a food photo and return structured nutrition data.
  Future<List<FoodLogEntry>> analyzePhoto(Uint8List imageBytes) async {
    final results = await analyzePhotoDetailed(imageBytes);
    return results.map((r) => r.entry).toList();
  }

  /// Analyze a food photo and return entries with confidence scores.
  Future<List<({FoodLogEntry entry, double confidence})>> analyzePhotoDetailed(
      Uint8List imageBytes) async {
    try {
      final prompt = _photoAnalysisPrompt();

      final content = Content.multi([
        TextPart(prompt),
        DataPart('image/jpeg', imageBytes),
      ]);

      final response = await _visionModel.generateContent([content]);
      final text = response.text;
      if (text == null || text.isEmpty) {
        throw Exception('AI returned an empty response. Please try again.');
      }

      return _parseFoodEntriesWithConfidence(text);
    } on SocketException {
      throw Exception('No internet connection. Please check your network.');
    } on FormatException {
      throw Exception('Could not understand the AI response. Please try again.');
    } on GenerativeAIException catch (e) {
      throw Exception('AI service error: ${e.message}');
    }
  }

  // ── NLP Food Parsing ────────────────────────────────────────────
  /// Parse a natural-language food description into nutrition entries.
  /// e.g. "2 eggs and toast with butter"
  Future<List<FoodLogEntry>> parseDescription(String description) async {
    try {
      final prompt = _nlpParsingPrompt(description);

      final content = Content.text(prompt);
      final response = await _textModel.generateContent([content]);
      final text = response.text;
      if (text == null || text.isEmpty) {
        throw Exception('AI returned an empty response. Please try again.');
      }

      return _parseFoodEntries(text);
    } on SocketException {
      throw Exception('No internet connection. Please check your network.');
    } on FormatException {
      throw Exception('Could not understand the AI response. Please try again.');
    } on GenerativeAIException catch (e) {
      throw Exception('AI service error: ${e.message}');
    }
  }

  // ── Chat ────────────────────────────────────────────────────────
  /// Start an AI coach chat session.
  ChatSession startChatSession({
    List<Content>? history,
    String? systemInstruction,
  }) {
    final chatModel = GenerativeModel(
      model: 'gemini-2.0-flash',
      apiKey: _apiKey,
      systemInstruction: Content.text(
        systemInstruction ?? _coachSystemPrompt(),
      ),
      generationConfig: GenerationConfig(
        temperature: 0.7,
        topP: 0.9,
        maxOutputTokens: 1024,
      ),
    );

    return chatModel.startChat(history: history);
  }

  // ── Meal Plan Generation ───────────────────────────────────────
  /// Generate a weekly meal plan based on target calories and dietary
  /// preferences. Returns a [MealPlan] with 7 days of meals.
  Future<MealPlan> generateMealPlan({
    required double targetCalories,
    String dietaryPreference = 'balanced',
    List<String> allergies = const [],
  }) async {
    try {
    final allergyNote = allergies.isNotEmpty
        ? 'The user has these allergies/restrictions: ${allergies.join(", ")}. AVOID these completely.'
        : '';

    final prompt = '''
You are a certified dietitian AI. Create a 7-day meal plan.

Requirements:
- Target: $targetCalories calories per day
- Preference: $dietaryPreference
$allergyNote

For each day (Monday through Sunday), provide breakfast, lunch, dinner, and 1 snack.

Return a JSON object with this exact structure:
{
  "days": [
    {
      "dayIndex": 0,
      "dayName": "Monday",
      "meals": [
        {
          "name": "Meal Name",
          "mealType": "breakfast",
          "description": "Brief preparation description",
          "servingSize": "amount and unit",
          "ingredients": ["ingredient1", "ingredient2"],
          "calories": 400,
          "protein": 25,
          "carbs": 40,
          "fat": 15,
          "fiber": 5,
          "sugar": 8
        }
      ]
    }
  ]
}

Ensure daily total is close to $targetCalories. Return ONLY valid JSON.
''';

    final mealModel = GenerativeModel(
      model: 'gemini-2.0-flash',
      apiKey: _apiKey,
      generationConfig: GenerationConfig(
        temperature: 0.6,
        topP: 0.9,
        maxOutputTokens: 8192,
        responseMimeType: 'application/json',
      ),
    );

    final response = await mealModel.generateContent([Content.text(prompt)]);
    final text = response.text;
    if (text == null || text.isEmpty) {
      throw Exception('AI returned an empty response. Please try again.');
    }

    var cleaned = text.trim();
    if (cleaned.startsWith('```')) {
      cleaned = cleaned.replaceAll(RegExp(r'^```\w*\n?'), '');
      cleaned = cleaned.replaceAll(RegExp(r'\n?```$'), '');
      cleaned = cleaned.trim();
    }

    final json = jsonDecode(cleaned) as Map<String, dynamic>;
    final daysJson = json['days'] as List<dynamic>;
    final now = DateTime.now();
    final weekStart = now.subtract(Duration(days: now.weekday - 1));

    final days = daysJson.map((d) {
      final dayMap = d as Map<String, dynamic>;
      final mealsJson = dayMap['meals'] as List<dynamic>;

      return MealPlanDay(
        dayIndex: dayMap['dayIndex'] as int? ?? 0,
        dayName: dayMap['dayName'] as String? ?? '',
        meals: mealsJson.map((m) {
          final mMap = m as Map<String, dynamic>;
          return PlannedMeal(
            name: mMap['name'] as String? ?? '',
            mealType: mMap['mealType'] as String? ?? 'snack',
            description: mMap['description'] as String? ?? '',
            servingSize: mMap['servingSize'] as String? ?? '1 serving',
            ingredients: (mMap['ingredients'] as List<dynamic>?)
                    ?.map((e) => e.toString())
                    .toList() ??
                [],
            nutrition: NutritionData(
              calories: (mMap['calories'] as num?)?.toDouble() ?? 0,
              protein: (mMap['protein'] as num?)?.toDouble() ?? 0,
              carbs: (mMap['carbs'] as num?)?.toDouble() ?? 0,
              fat: (mMap['fat'] as num?)?.toDouble() ?? 0,
              fiber: (mMap['fiber'] as num?)?.toDouble() ?? 0,
              sugar: (mMap['sugar'] as num?)?.toDouble() ?? 0,
            ),
          );
        }).toList(),
      );
    }).toList();

    return MealPlan(
      id: '',
      userId: '',
      weekStart: weekStart,
      days: days,
      targetCalories: targetCalories,
      dietaryPreference: dietaryPreference,
      createdAt: now,
    );
    } on SocketException {
      throw Exception('No internet connection. Please check your network.');
    } on FormatException {
      throw Exception('Could not understand the AI response. Please try again.');
    } on GenerativeAIException catch (e) {
      throw Exception('AI service error: ${e.message}');
    }
  }

  // ── Convenience for Chat Screen ─────────────────────────────────
  /// One-shot nutrition coach chat. Sends a message with context and
  /// returns the AI response text.
  Future<String> coachChat({
    required String message,
    String? nutritionContext,
    List<Map<String, String>>? history,
  }) async {
    try {
    final systemPrompt = _coachSystemPrompt() +
        (nutritionContext != null ? '\n\nCurrent user data: $nutritionContext' : '');

    final chatModel = GenerativeModel(
      model: 'gemini-2.0-flash',
      apiKey: _apiKey,
      systemInstruction: Content.text(systemPrompt),
      generationConfig: GenerationConfig(
        temperature: 0.7,
        topP: 0.9,
        maxOutputTokens: 1024,
      ),
    );

    // Build Content history
    final historyContent = <Content>[];
    if (history != null) {
      for (final h in history) {
        historyContent.add(Content(h['role'] ?? 'user', [TextPart(h['text'] ?? '')]));
      }
    }

    final chat = chatModel.startChat(history: historyContent);
    final response = await chat.sendMessage(Content.text(message));
    return response.text ?? 'I couldn\'t generate a response.';
    } on SocketException {
      throw Exception('No internet connection. Please check your network.');
    } on GenerativeAIException catch (e) {
      throw Exception('AI service error: ${e.message}');
    }
  }

  // ── Convenience for Log Screen ─────────────────────────────────
  /// Parse a food description and return a simple map with top-level fields.
  Future<Map<String, dynamic>> parseFoodDescription(String description) async {
    final entries = await parseDescription(description);
    if (entries.isEmpty) {
      throw Exception('No food items identified');
    }
    final first = entries.first;
    return {
      'foodName': first.foodName,
      'nutrition': first.nutrition,
      'servingSize': '${first.servingSize} ${first.servingUnit}',
    };
  }

  // ── Private helpers ─────────────────────────────────────────────

  String _photoAnalysisPrompt() => '''
You are a professional nutritionist AI. Analyze this food image and identify every food item visible.

For each food item, return a JSON array of objects with:
- "name": string (food name)
- "servingSize": string (e.g. "1 cup", "100g", "1 medium")
- "calories": number
- "protein": number (grams)
- "carbs": number (grams)
- "fat": number (grams)
- "fiber": number (grams)
- "sugar": number (grams)
- "sodium": number (mg)
- "vitaminA": number (mcg RAE)
- "vitaminC": number (mg)
- "vitaminD": number (mcg)
- "calcium": number (mg)
- "iron": number (mg)
- "potassium": number (mg)
- "confidence": number (0.0 to 1.0, your confidence in the identification)

Return ONLY a JSON array. No markdown, no explanation.
If you cannot identify the food, return an empty array [].
''';

  String _nlpParsingPrompt(String description) => '''
You are a professional nutritionist AI. Parse this food description into individual food items with full nutritional data.

Description: "$description"

For each food item, return a JSON array of objects with:
- "name": string (food name)
- "servingSize": string (e.g. "1 cup", "100g", "1 medium")
- "calories": number
- "protein": number (grams)
- "carbs": number (grams)
- "fat": number (grams)
- "fiber": number (grams)
- "sugar": number (grams)
- "sodium": number (mg)
- "vitaminA": number (mcg RAE)
- "vitaminC": number (mg)
- "vitaminD": number (mcg)
- "calcium": number (mg)
- "iron": number (mg)
- "potassium": number (mg)

Return ONLY a JSON array. No markdown, no explanation.
''';

  String _coachSystemPrompt() => '''
You are NutriTrack AI Coach — a friendly, knowledgeable nutrition advisor.

Guidelines:
- Give concise, actionable nutrition advice
- Reference the user's logged meals when relevant
- Suggest healthier alternatives when asked
- Be encouraging but honest about nutritional choices
- Use metric and imperial units as appropriate
- Keep responses under 200 words unless the user asks for detail
- Never diagnose medical conditions; recommend consulting a doctor
''';

  List<FoodLogEntry> _parseFoodEntries(String jsonText) {
    return _parseFoodEntriesWithConfidence(jsonText)
        .map((r) => r.entry)
        .toList();
  }

  List<({FoodLogEntry entry, double confidence})>
      _parseFoodEntriesWithConfidence(String jsonText) {
    // Strip markdown code fences if present
    var cleaned = jsonText.trim();
    if (cleaned.startsWith('```')) {
      cleaned = cleaned.replaceAll(RegExp(r'^```\w*\n?'), '');
      cleaned = cleaned.replaceAll(RegExp(r'\n?```$'), '');
      cleaned = cleaned.trim();
    }

    final List<dynamic> items = jsonDecode(cleaned) as List<dynamic>;
    final now = DateTime.now();

    return items.map((item) {
      final map = item as Map<String, dynamic>;

      // Parse serving size: AI returns strings like "1 cup", "100g"
      final rawServing = map['servingSize'] as String? ?? '1 serving';
      final servingMatch = RegExp(r'([\d.]+)\s*(.*)').firstMatch(rawServing);
      final servingSizeNum =
          double.tryParse(servingMatch?.group(1) ?? '1') ?? 1;
      final servingUnit = (servingMatch?.group(2) ?? 'serving').trim();

      final confidence = (map['confidence'] as num?)?.toDouble() ?? 0.7;

      final entry = FoodLogEntry(
        id: '',
        userId: '',
        date: now,
        mealType: MealType.snack,
        foodName: map['name'] as String? ?? 'Unknown',
        servingSize: servingSizeNum,
        servingUnit: servingUnit.isEmpty ? 'serving' : servingUnit,
        source: FoodSource.photoAi,
        nutrition: NutritionData(
          calories: (map['calories'] as num?)?.toDouble() ?? 0,
          protein: (map['protein'] as num?)?.toDouble() ?? 0,
          carbs: (map['carbs'] as num?)?.toDouble() ?? 0,
          fat: (map['fat'] as num?)?.toDouble() ?? 0,
          fiber: (map['fiber'] as num?)?.toDouble() ?? 0,
          sugar: (map['sugar'] as num?)?.toDouble() ?? 0,
          vitamins: {
            'vitaminA': (map['vitaminA'] as num?)?.toDouble() ?? 0,
            'vitaminC': (map['vitaminC'] as num?)?.toDouble() ?? 0,
            'vitaminD': (map['vitaminD'] as num?)?.toDouble() ?? 0,
          },
          minerals: {
            'calcium': (map['calcium'] as num?)?.toDouble() ?? 0,
            'iron': (map['iron'] as num?)?.toDouble() ?? 0,
            'potassium': (map['potassium'] as num?)?.toDouble() ?? 0,
            'sodium': (map['sodium'] as num?)?.toDouble() ?? 0,
          },
        ),
        createdAt: now,
      );

      return (entry: entry, confidence: confidence);
    }).toList();
  }
}
