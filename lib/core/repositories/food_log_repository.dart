import '../models/food_log_model.dart';

/// Abstraction over Firestore food-log CRUD — makes the data layer
/// testable and swappable (e.g. for a local cache layer later).
abstract class FoodLogRepository {
  /// Stream of logs for a single day.
  Stream<List<FoodLogEntry>> watchDay(String userId, DateTime date);

  /// All logs between [start] (inclusive) and [end] (exclusive).
  Future<List<FoodLogEntry>> fetchRange(
    String userId,
    DateTime start,
    DateTime end,
  );

  /// Saves a new log entry; returns the generated document ID.
  Future<String> add(FoodLogEntry entry);

  /// Removes a log entry.
  Future<void> delete(String userId, String entryId);
}
