/// Severity classification for a detected crash event.
///
/// Mirrors the `low`, `medium`, and `high` values used in
/// `/shared/constants/app_constants.json`.
enum CrashSeverity {
  low,
  medium,
  high;

  /// Human-readable label for UI display and logging.
  String get label {
    switch (this) {
      case CrashSeverity.low:
        return 'Low';
      case CrashSeverity.medium:
        return 'Medium';
      case CrashSeverity.high:
        return 'High';
    }
  }

  /// Lowercase wire value suitable for JSON serialization.
  String toJson() => name;
}
