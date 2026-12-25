import 'package:flutter_test/flutter_test.dart';
import 'package:vazhiguard_mobile/models/crash_severity.dart';
import 'package:vazhiguard_mobile/models/sensor_sample.dart';
import 'package:vazhiguard_mobile/services/crash_detector.dart';

void main() {
  final baseTime = DateTime.utc(2026, 1, 1, 10, 0, 0);

  AccelerometerSample accelAtG(double g, int offsetSeconds) =>
      AccelerometerSample(
        x: 0,
        y: 0,
        z: g * standardGravityMetersPerSecSq,
        timestamp: baseTime.add(Duration(seconds: offsetSeconds)),
      );

  GyroscopeSample gyroAt(double radPerSec, int offsetSeconds) =>
      GyroscopeSample(
        x: radPerSec,
        y: 0,
        z: 0,
        timestamp: baseTime.add(Duration(seconds: offsetSeconds)),
      );

  SpeedSample speedAt(double kmh, int offsetSeconds) => SpeedSample(
        speedKmh: kmh,
        timestamp: baseTime.add(Duration(seconds: offsetSeconds)),
      );

  group('CrashDetector (all three checks required)', () {
    test('emits CrashEvent when impact, speed drop, and 10s stillness all pass',
        () async {
      final detector = CrashDetector();
      addTearDown(detector.dispose);

      final emitted = <dynamic>[];
      final sub = detector.onCrashDetected.listen(emitted.add);
      addTearDown(sub.cancel);

      // Pre-impact speed above 25 km/h
      detector.addSpeedSample(speedAt(50.0, 0));
      // Impact spike above 4g (6.5g)
      expect(detector.addAccelerometerSample(accelAtG(6.5, 1)), isNull);
      detector.addGyroscopeSample(gyroAt(4.0, 1));
      // Sharp speed drop to near zero
      detector.addSpeedSample(speedAt(0.0, 2));

      // Stillness from t=2s through t=11s (9s elapsed -> not yet confirmed)
      for (var s = 2; s <= 11; s++) {
        detector.addGyroscopeSample(gyroAt(0.0, s));
        expect(detector.addAccelerometerSample(accelAtG(1.0, s)), isNull);
      }

      // t=12s completes 10 seconds of stillness
      detector.addGyroscopeSample(gyroAt(0.0, 12));
      final event = detector.addAccelerometerSample(accelAtG(1.0, 12));

      expect(event, isNotNull);
      expect(event!.severity, CrashSeverity.medium);
      expect(event.impactForceG, closeTo(6.5, 0.01));
      expect(event.speedBeforeImpactKmh, closeTo(50.0, 0.01));
      expect(event.speedAfterImpactKmh, closeTo(0.0, 0.01));
      expect(event.stillnessDuration, const Duration(seconds: 10));
      expect(event.timestamp, baseTime.add(const Duration(seconds: 12)));
      expect(event.isSimulated, isFalse);

      await Future<void>.delayed(Duration.zero);
      expect(emitted.length, 1);
    });

    test('does NOT trigger on impact spike + stillness without speed drop', () {
      final detector = CrashDetector();
      addTearDown(detector.dispose);

      // Pre-impact speed below 25 km/h (e.g., phone dropped while walking)
      detector.addSpeedSample(speedAt(5.0, 0));
      expect(detector.addAccelerometerSample(accelAtG(6.0, 1)), isNull);
      detector.addSpeedSample(speedAt(0.0, 2));

      for (var s = 2; s <= 13; s++) {
        detector.addGyroscopeSample(gyroAt(0.0, s));
        expect(detector.addAccelerometerSample(accelAtG(1.0, s)), isNull);
      }

      expect(detector.state, CrashDetectorState.monitoring);
    });

    test('does NOT trigger when phone moves before 10 seconds of stillness', () {
      final detector = CrashDetector();
      addTearDown(detector.dispose);

      detector.addSpeedSample(speedAt(45.0, 0));
      expect(detector.addAccelerometerSample(accelAtG(6.0, 1)), isNull);
      detector.addSpeedSample(speedAt(0.0, 2));

      for (var s = 2; s <= 9; s++) {
        detector.addGyroscopeSample(gyroAt(0.0, s));
        expect(detector.addAccelerometerSample(accelAtG(1.0, s)), isNull);
      }

      // Movement at t=10s (before 10s elapsed) cancels candidate
      detector.addGyroscopeSample(gyroAt(2.0, 10));
      expect(detector.state, CrashDetectorState.monitoring);

      // Remaining still afterwards without a new impact must not trigger
      for (var s = 11; s <= 22; s++) {
        detector.addGyroscopeSample(gyroAt(0.0, s));
        expect(detector.addAccelerometerSample(accelAtG(1.0, s)), isNull);
      }
    });

    test('does NOT trigger when acceleration stays at or below 4g', () {
      final detector = CrashDetector();
      addTearDown(detector.dispose);

      detector.addSpeedSample(speedAt(60.0, 0));
      expect(detector.addAccelerometerSample(accelAtG(3.9, 1)), isNull);
      detector.addSpeedSample(speedAt(0.0, 2));

      for (var s = 2; s <= 13; s++) {
        expect(detector.addAccelerometerSample(accelAtG(1.0, s)), isNull);
      }
      expect(detector.state, CrashDetectorState.monitoring);
    });
  });
}
