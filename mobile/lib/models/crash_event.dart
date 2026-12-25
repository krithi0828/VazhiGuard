import 'crash_severity.dart';

/// Immutable record representing a confirmed crash event.
///
/// Only constructed after all three safety-critical checks succeed:
/// 1. Impact spike above the g-force threshold (~4g).
/// 2. Sharp speed drop from above 25 km/h to near zero.
/// 3. Continuous post-impact stillness for 10 seconds.
class CrashEvent {
  const CrashEvent({
    required this.timestamp,
    required this.severity,
    required this.severityScore,
    required this.impactForceG,
    required this.speedBeforeImpactKmh,
    required this.speedAfterImpactKmh,
    required this.stillnessDuration,
    this.peakRotationRadPerSec = 0.0,
    this.isSimulated = false,
  });

  /// Time at which the crash was confirmed (end of the stillness window).
  final DateTime timestamp;

  /// Discrete severity band derived from impact force and pre-impact speed.
  final CrashSeverity severity;

  /// Numeric severity score in the range [0.0, 100.0] used to pick [severity].
  final double severityScore;

  /// Peak total acceleration recorded during the impact window (in g).
  final double impactForceG;

  /// Highest recorded speed shortly before the impact spike (in km/h).
  final double speedBeforeImpactKmh;

  /// Lowest recorded speed after the impact spike (in km/h).
  final double speedAfterImpactKmh;

  /// Duration the phone remained still after impact before confirmation.
  final Duration stillnessDuration;

  /// Peak gyroscope angular speed recorded during the impact window (rad/s).
  final double peakRotationRadPerSec;

  /// True when generated via test/simulation mode rather than live sensors.
  final bool isSimulated;

  /// Converts the event into a JSON-compatible map for logging or API payloads.
  Map<String, dynamic> toJson() => {
        'timestamp': timestamp.toUtc().toIso8601String(),
        'severity': severity.toJson(),
        'severityScore': severityScore,
        'impactForceG': impactForceG,
        'speedBeforeImpactKmh': speedBeforeImpactKmh,
        'speedAfterImpactKmh': speedAfterImpactKmh,
        'stillnessDurationSeconds': stillnessDuration.inSeconds,
        'peakRotationRadPerSec': peakRotationRadPerSec,
        'isSimulated': isSimulated,
      };
}
