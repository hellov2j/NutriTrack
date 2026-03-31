import 'package:cloud_firestore/cloud_firestore.dart';

import '../constants/firestore_paths.dart';
import '../models/food_log_model.dart';
import 'food_log_repository.dart';

/// Firestore-backed implementation of [FoodLogRepository].
class FirestoreFoodLogRepository implements FoodLogRepository {
  final FirebaseFirestore _firestore;

  FirestoreFoodLogRepository(this._firestore);

  CollectionReference<Map<String, dynamic>> _logsCollection(String userId) =>
      _firestore
          .collection(FirestorePaths.users)
          .doc(userId)
          .collection(FirestorePaths.foodLogs);

  @override
  Stream<List<FoodLogEntry>> watchDay(String userId, DateTime date) {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    return _logsCollection(userId)
        .where(FirestorePaths.date,
            isGreaterThanOrEqualTo: startOfDay.toIso8601String())
        .where(FirestorePaths.date,
            isLessThan: endOfDay.toIso8601String())
        .orderBy(FirestorePaths.date)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) =>
                FoodLogEntry.fromJson({...doc.data(), 'id': doc.id}))
            .toList());
  }

  @override
  Future<List<FoodLogEntry>> fetchRange(
    String userId,
    DateTime start,
    DateTime end,
  ) async {
    final snap = await _logsCollection(userId)
        .where(FirestorePaths.date,
            isGreaterThanOrEqualTo: start.toIso8601String())
        .where(FirestorePaths.date,
            isLessThan: end.toIso8601String())
        .get();
    return snap.docs
        .map(
            (doc) => FoodLogEntry.fromJson({...doc.data(), 'id': doc.id}))
        .toList();
  }

  @override
  Future<String> add(FoodLogEntry entry) async {
    final docRef = await _logsCollection(entry.userId).add(entry.toJson());
    return docRef.id;
  }

  @override
  Future<void> delete(String userId, String entryId) async {
    await _logsCollection(userId).doc(entryId).delete();
  }
}
