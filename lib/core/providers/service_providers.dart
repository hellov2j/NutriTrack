import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../repositories/food_log_repository.dart';
import '../repositories/firestore_food_log_repository.dart';
import '../services/gemini_service.dart';
import '../services/barcode_service.dart';
import 'auth_providers.dart';

// ── API Key ───────────────────────────────────────────────────────
/// Override this in main.dart with your Gemini API key.
/// Example: `ProviderScope(overrides: [geminiApiKeyProvider.overrideWithValue('...')], ...)`
final geminiApiKeyProvider = Provider<String>(
  (ref) => const String.fromEnvironment('GEMINI_API_KEY'),
);

// ── GeminiService ─────────────────────────────────────────────────
final geminiServiceProvider = Provider<GeminiService>((ref) {
  final apiKey = ref.watch(geminiApiKeyProvider);
  return GeminiService(apiKey: apiKey);
});

// ── BarcodeService ────────────────────────────────────────────────
final barcodeServiceProvider = Provider<BarcodeService>((ref) {
  return BarcodeService();
});

// ── FoodLogRepository ─────────────────────────────────────────────
final foodLogRepositoryProvider = Provider<FoodLogRepository>((ref) {
  return FirestoreFoodLogRepository(ref.watch(firestoreProvider));
});
