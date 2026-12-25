import 'package:flutter_test/flutter_test.dart';
import 'package:vazhiguard_mobile/models/crash_severity.dart';
import 'package:vazhiguard_mobile/services/crash_scoring.dart';

void main() {
  group('CrashScoring.calculateScore', () {
    test('returns 0 at or below baseline thresholds', () {
      expect(
        CrashScoring.calculateScore(
          impactForceG: 4.0,
          speedBeforeImpactKmh: 25.0,
        ),
        closeTo(0.0, 0.001),
      );
      expect(
        CrashScoring.calculateScore(
          impactForceG: 2.0,
          speedBeforeImpactKmh: 10.0,
        ),
        closeTo(0.0, 0.001),
      );
    });

    test('returns 100 at or above severe upper bounds', () {
      expect(
        CrashScoring.calculateScore(
          impactForceG: 10.0,
          speedBeforeImpactKmh: 100.0,
        ),
        closeTo(100.0, 0.001),
      );
      expect(
        CrashScoring.calculateScore(
          impactForceG: 16.0,
          speedBeforeImpactKmh: 150.0,
        ),
        closeTo(100.0, 0.001),
      );
    });

    test('weights impact force at 60% and pre-impact speed at 40%', () {
      // Midpoint impact (7g -> 0.5 * 60 = 30), baseline speed (0)
      expect(
        CrashScoring.calculateScore(
          impactForceG: 7.0,
          speedBeforeImpactKmh: 25.0,
        ),
        closeTo(30.0, 0.001),
      );

      // Baseline impact (0), midpoint speed (62.5 km/h -> 0.5 * 40 = 20)
      expect(
        CrashScoring.calculateScore(
          impactForceG: 4.0,
          speedBeforeImpactKmh: 62.5,
        ),
        closeTo(20.0, 0.001),
      );
    });

    test('throws ArgumentError for NaN or infinite inputs', () {
      expect(
        () => CrashScoring.calculateScore(
          impactForceG: double.nan,
          speedBeforeImpactKmh: 50.0,
        ),
        throwsArgumentError,
      );
      expect(
        () => CrashScoring.calculateScore(
          impactForceG: 6.0,
          speedBeforeImpactKmh: double.infinity,
        ),
        throwsArgumentError,
      );
    });
  });

  group('CrashScoring.classifySeverity', () {
    test('classifies minor impact at moderate speed as low', () {
      final severity = CrashScoring.classifySeverity(
        impactForceG: 4.5,
        speedBeforeImpactKmh: 30.0,
      );
      expect(severity, CrashSeverity.low);
      expect(severity.label, 'Low');
    });

    test('classifies moderate impact and speed as medium', () {
      final severity = CrashScoring.classifySeverity(
        impactForceG: 6.5,
        speedBeforeImpactKmh: 50.0,
      );
      expect(severity, CrashSeverity.medium);
      expect(severity.label, 'Medium');
    });

    test('classifies strong impact and high speed as high', () {
      final severity = CrashScoring.classifySeverity(
        impactForceG: 9.0,
        speedBeforeImpactKmh: 80.0,
      );
      expect(severity, CrashSeverity.high);
      expect(severity.label, 'High');
    });

    test('classifies exact boundary scores accurately', () {
      // Score == 30.0 -> medium
      expect(
        CrashScoring.classifySeverity(
          impactForceG: 7.0,
          speedBeforeImpactKmh: 25.0,
        ),
        CrashSeverity.medium,
      );

      // Score just below 30.0 -> low
      expect(
        CrashScoring.classifySeverity(
          impactForceG: 6.9,
          speedBeforeImpactKmh: 25.0,
        ),
        CrashSeverity.low,
      );

      // Score >= 65.0 -> high (10g -> 60 + 40 km/h -> 8 = 68)
      expect(
        CrashScoring.classifySeverity(
          impactForceG: 10.0,
          speedBeforeImpactKmh: 40.0,
        ),
        CrashSeverity.high,
      );
    });
  });
}
