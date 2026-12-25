import '../models/crash_severity.dart';

/// Pure scoring module that classifies crash severity from impact force (g)
/// and pre-impact vehicle speed (km/h).
///
/// Kept completely separate from sensor reading and crash detection so that
/// thresholds can be tuned and unit tested independently.
class CrashScoring {
  CrashScoring._();

  /// Baseline impact force matching the crash detection threshold (g).
  static const double baselineImpactG = 4.0;

  /// Impact force representing a full-weight severe collision (g).
  static const double severeImpactG = 10.0;

  /// Baseline pre-impact speed matching the crash detection threshold (km/h).
  static const double baselineSpeedKmh = 25.0;

  /// Pre-impact speed representing a full-weight high-speed collision (km/h).
  static const double highSpeedKmh = 100.0;

  /// Weight assigned to impact force (60% of the total 100-point score).
  static const double impactWeight = 60.0;

  /// Weight assigned to pre-impact speed (40% of the total 100-point score).
  static const double speedWeight = 40.0;

  /// Minimum score required for [CrashSeverity.medium].
  static const double mediumThreshold = 30.0;

  /// Minimum score required for [CrashSeverity.high].
  static const double highThreshold = 65.0;

  /// Computes a normalized severity score in the range [0.0, 100.0].
  ///
  /// Both inputs are linearly mapped between their baseline crash thresholds
  /// and severe upper bounds, clamped to [0.0, 1.0], and combined using
  /// [impactWeight] (60%) and [speedWeight] (40%).
  ///
  /// Throws an [ArgumentError] if either value is `NaN` or infinite.
  static double calculateScore({
    required double impactForceG,
    required double speedBeforeImpactKmh,
  }) {
    if (!impactForceG.isFinite || !speedBeforeImpactKmh.isFinite) {
      throw ArgumentError(
        'Impact force and pre-impact speed must be finite numbers.',
      );
    }

    // Clamp each component to [0.0, 1.0] so values below baseline contribute 0
    // and extreme spikes cap cleanly at the maximum component weight.
    final normalizedImpact = ((impactForceG - baselineImpactG) /
            (severeImpactG - baselineImpactG))
        .clamp(0.0, 1.0);

    final normalizedSpeed = ((speedBeforeImpactKmh - baselineSpeedKmh) /
            (highSpeedKmh - baselineSpeedKmh))
        .clamp(0.0, 1.0);

    return (normalizedImpact * impactWeight) + (normalizedSpeed * speedWeight);
  }

  /// Classifies a crash into [CrashSeverity.low], [CrashSeverity.medium], or
  /// [CrashSeverity.high] based on [impactForceG] and [speedBeforeImpactKmh].
  static CrashSeverity classifySeverity({
    required double impactForceG,
    required double speedBeforeImpactKmh,
  }) {
    final score = calculateScore(
      impactForceG: impactForceG,
      speedBeforeImpactKmh: speedBeforeImpactKmh,
    );

    if (score >= highThreshold) {
      return CrashSeverity.high;
    }
    if (score >= mediumThreshold) {
      return CrashSeverity.medium;
    }
    return CrashSeverity.low;
  }
}
