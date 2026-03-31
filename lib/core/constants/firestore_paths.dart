/// Firestore collection / field name constants.
/// Centralising these avoids typo-bugs and makes renaming a one-line change.
abstract final class FirestorePaths {
  // ── Collections ──────────────────────────────────────────────────
  static const users = 'users';
  static const foodLogs = 'foodLogs';

  // ── Field names ──────────────────────────────────────────────────
  static const date = 'date';
}
