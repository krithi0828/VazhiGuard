import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../models/sensor_sample.dart';

/// Abstraction over hardware or simulated sensor streams.
///
/// Decoupling [CrashDetector] from platform plugins enables deterministic
/// unit tests and a built-in simulation mode without real sensors.
abstract class SensorDataSource {
  Stream<AccelerometerSample> get accelerometerStream;
  Stream<GyroscopeSample> get gyroscopeStream;
  Stream<SpeedSample> get speedStream;
  bool get isSimulated;
}

/// Live hardware sensor implementation backed by `sensors_plus` and
/// `geolocator`.
class HardwareSensorDataSource implements SensorDataSource {
  HardwareSensorDataSource({
    this.locationSettings = const LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 0,
    ),
  });

  final LocationSettings locationSettings;

  @override
  bool get isSimulated => false;

  @override
  Stream<AccelerometerSample> get accelerometerStream =>
      accelerometerEventStream().map(
        (event) => AccelerometerSample(
          x: event.x,
          y: event.y,
          z: event.z,
          timestamp: event.timestamp,
        ),
      );

  @override
  Stream<GyroscopeSample> get gyroscopeStream => gyroscopeEventStream().map(
        (event) => GyroscopeSample(
          x: event.x,
          y: event.y,
          z: event.z,
          timestamp: event.timestamp,
        ),
      );

  @override
  Stream<SpeedSample> get speedStream =>
      Geolocator.getPositionStream(locationSettings: locationSettings).map(
        (position) {
          // Geolocator reports speed in m/s; clamp negative sentinel values.
          final speedMs = position.speed < 0 ? 0.0 : position.speed;
          return SpeedSample(
            speedKmh: speedMs * 3.6,
            timestamp: position.timestamp,
          );
        },
      );
}

/// Synthetic sensor stream generator for test and simulation mode.
///
/// Emits a controlled sequence covering all three crash conditions:
/// 1. Pre-impact cruising speed above 25 km/h.
/// 2. Impact spike above 4g with rotational jerk on the gyroscope.
/// 3. Speed drop to near zero followed by 10+ seconds of stillness.
class SimulatedSensorDataSource implements SensorDataSource {
  SimulatedSensorDataSource({
    this.impactForceG = 6.5,
    this.speedBeforeImpactKmh = 48.0,
    this.speedAfterImpactKmh = 0.0,
    this.peakRotationRadPerSec = 4.2,
    this.stillnessDuration = const Duration(seconds: 10),
    DateTime? startTime,
  }) : startTime = startTime ?? DateTime.now().toUtc();

  final double impactForceG;
  final double speedBeforeImpactKmh;
  final double speedAfterImpactKmh;
  final double peakRotationRadPerSec;
  final Duration stillnessDuration;
  final DateTime startTime;

  final StreamController<AccelerometerSample> _accelController =
      StreamController<AccelerometerSample>.broadcast();
  final StreamController<GyroscopeSample> _gyroController =
      StreamController<GyroscopeSample>.broadcast();
  final StreamController<SpeedSample> _speedController =
      StreamController<SpeedSample>.broadcast();

  @override
  bool get isSimulated => true;

  @override
  Stream<AccelerometerSample> get accelerometerStream =>
      _accelController.stream;

  @override
  Stream<GyroscopeSample> get gyroscopeStream => _gyroController.stream;

  @override
  Stream<SpeedSample> get speedStream => _speedController.stream;

  /// Emits the full synthetic crash timeline into the streams.
  ///
  /// Sample timestamps advance by real simulated seconds so [CrashDetector]
  /// validates the full 10-second stillness requirement without blocking
  /// tests or manual simulation runs.
  void emitSimulatedCrash() {
    // Step 1: Pre-impact cruising speed.
    _speedController.add(
      SpeedSample(
        speedKmh: speedBeforeImpactKmh,
        timestamp: startTime,
      ),
    );
    _accelController.add(
      AccelerometerSample(
        x: 0,
        y: 0,
        z: standardGravityMetersPerSecSq,
        timestamp: startTime,
      ),
    );

    // Step 2: Impact spike + sharp gyroscope rotation at t + 1s.
    final impactTime = startTime.add(const Duration(seconds: 1));
    _accelController.add(
      AccelerometerSample(
        x: impactForceG * standardGravityMetersPerSecSq,
        y: 0,
        z: 0,
        timestamp: impactTime,
      ),
    );
    _gyroController.add(
      GyroscopeSample(
        x: peakRotationRadPerSec,
        y: 0,
        z: 0,
        timestamp: impactTime,
      ),
    );

    // Step 3: Sharp deceleration to near zero right after impact.
    _speedController.add(
      SpeedSample(
        speedKmh: speedAfterImpactKmh,
        timestamp: impactTime.add(const Duration(milliseconds: 500)),
      ),
    );

    // Step 4: Stationary readings spanning the full stillness duration.
    final totalSeconds = stillnessDuration.inSeconds + 1;
    for (var s = 1; s <= totalSeconds; s++) {
      final t = impactTime.add(Duration(seconds: s));
      _gyroController.add(
        GyroscopeSample(x: 0, y: 0, z: 0, timestamp: t),
      );
      _accelController.add(
        AccelerometerSample(
          x: 0,
          y: 0,
          z: standardGravityMetersPerSecSq,
          timestamp: t,
        ),
      );
    }
  }

  Future<void> dispose() async {
    await Future.wait([
      _accelController.close(),
      _gyroController.close(),
      _speedController.close(),
    ]);
  }
}
