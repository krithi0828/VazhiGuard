import 'dart:math' as math;

/// Acceleration due to gravity in m/s² used to convert accelerometer readings
/// from m/s² into g-force units.
const double standardGravityMetersPerSecSq = 9.80665;

/// Single reading from the device accelerometer (including gravity), in m/s².
class AccelerometerSample {
  const AccelerometerSample({
    required this.x,
    required this.y,
    required this.z,
    required this.timestamp,
  });

  final double x;
  final double y;
  final double z;
  final DateTime timestamp;

  /// Total acceleration magnitude in m/s².
  double get magnitudeMetersPerSecSq => math.sqrt(x * x + y * y + z * z);

  /// Total acceleration magnitude normalized to Earth gravity (g).
  ///
  /// A stationary phone reads approximately 1.0g because gravity is included.
  double get magnitudeG =>
      magnitudeMetersPerSecSq / standardGravityMetersPerSecSq;
}

/// Single reading from the device gyroscope, in radians per second (rad/s).
class GyroscopeSample {
  const GyroscopeSample({
    required this.x,
    required this.y,
    required this.z,
    required this.timestamp,
  });

  final double x;
  final double y;
  final double z;
  final DateTime timestamp;

  /// Total rotational speed magnitude in rad/s.
  ///
  /// Used to confirm the device is truly stationary (not rotating or being
  /// picked up) during the post-impact stillness window.
  double get angularSpeedRadPerSec => math.sqrt(x * x + y * y + z * z);
}

/// Single speed measurement from GPS/location services, in km/h.
class SpeedSample {
  const SpeedSample({
    required this.speedKmh,
    required this.timestamp,
  });

  final double speedKmh;
  final DateTime timestamp;
}
