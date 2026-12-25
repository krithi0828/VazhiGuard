import 'dart:async';

import '../models/crash_event.dart';
import '../models/sensor_sample.dart';
import 'crash_scoring.dart';

/// Internal state of the three-check crash detection state machine.
enum CrashDetectorState {
  /// Listening continuously for an impact spike above the g-force threshold.
  monitoring,

  /// Impact spike detected; verifying speed drop and 10s post-crash stillness.
  awaitingStillness,
}

/// Evaluates accelerometer, gyroscope, and speed streams to detect crashes.
///
/// Safety-critical rule: an event is emitted ONLY when ALL three checks pass:
/// 1. Impact spike above ~4g ([impactThresholdG]).
/// 2. Sharp speed drop from above 25 km/h ([minPreImpactSpeedKmh]) to near
///    zero ([nearZeroSpeedKmh]).
/// 3. Phone remains continuously still (accelerometer and gyroscope) for
///    10 seconds ([requiredStillnessDuration]) after impact.
class CrashDetector {
  CrashDetector({
    this.impactThresholdG = 4.0,
    this.minPreImpactSpeedKmh = 25.0,
    this.nearZeroSpeedKmh = 5.0,
    this.requiredStillnessDuration = const Duration(seconds: 10),
    this.preImpactSpeedWindow = const Duration(seconds: 5),
    this.impactGracePeriod = const Duration(seconds: 1),
    this.stillnessAccelToleranceG = 0.35,
    this.stillnessGyroToleranceRadPerSec = 0.5,
  });

  /// Minimum total acceleration (in g) required to flag an impact spike.
  final double impactThresholdG;

  /// Minimum pre-impact speed (km/h) required to satisfy the speed-drop check.
  final double minPreImpactSpeedKmh;

  /// Maximum post-impact speed (km/h) treated as "near zero".
  final double nearZeroSpeedKmh;

  /// Continuous stillness duration required after impact to confirm a crash.
  final Duration requiredStillnessDuration;

  /// Lookback window for capturing the rider's speed right before impact.
  final Duration preImpactSpeedWindow;

  /// Short grace window after initial impact so tumbling/rebound readings
  /// update peak metrics instead of immediately cancelling a real crash.
  final Duration impactGracePeriod;

  /// Maximum allowed deviation from 1.0g during the stillness window.
  final double stillnessAccelToleranceG;

  /// Maximum allowed gyroscope angular speed (rad/s) during stillness.
  final double stillnessGyroToleranceRadPerSec;

  final StreamController<CrashEvent> _crashController =
      StreamController<CrashEvent>.broadcast();

  /// Broadcast stream of confirmed [CrashEvent]s.
  Stream<CrashEvent> get onCrashDetected => _crashController.stream;

  /// Current state of the detector.
  CrashDetectorState get state => _state;
  CrashDetectorState _state = CrashDetectorState.monitoring;

  // Rolling buffer of recent speed samples for pre-impact speed lookup.
  final List<SpeedSample> _recentSpeeds = [];

  // Candidate crash state accumulated while in [CrashDetectorState.awaitingStillness].
  DateTime? _impactTimestamp;
  DateTime? _stillnessStartTimestamp;
  double _peakImpactG = 0.0;
  double _peakRotationRadPerSec = 0.0;
  double _speedBeforeImpactKmh = 0.0;
  double _lowestPostImpactSpeedKmh = double.infinity;
  bool _isSimulatedRun = false;

  /// Feeds a speed reading (km/h) into the detector.
  ///
  /// During monitoring, samples populate the pre-impact rolling window.
  /// After impact, samples track the lowest post-impact speed to verify the
  /// sharp deceleration to near zero.
  void addSpeedSample(SpeedSample sample) {
    _recentSpeeds.add(sample);
    final cutoff = sample.timestamp.subtract(preImpactSpeedWindow);
    _recentSpeeds.removeWhere((s) => s.timestamp.isBefore(cutoff));

    if (_state == CrashDetectorState.awaitingStillness) {
      if (sample.speedKmh < _lowestPostImpactSpeedKmh) {
        _lowestPostImpactSpeedKmh = sample.speedKmh;
      }
    }
  }

  /// Feeds a gyroscope reading (rad/s) into the detector.
  ///
  /// Tracks peak rotational velocity during the impact window and cancels
  /// the candidate crash if the device rotates beyond
  /// [stillnessGyroToleranceRadPerSec] after the grace period.
  void addGyroscopeSample(GyroscopeSample sample) {
    if (_state != CrashDetectorState.awaitingStillness) {
      return;
    }

    final angularSpeed = sample.angularSpeedRadPerSec;
    if (angularSpeed > _peakRotationRadPerSec) {
      _peakRotationRadPerSec = angularSpeed;
    }

    final isStill = angularSpeed <= stillnessGyroToleranceRadPerSec;
    if (!isStill) {
      if (_isPastGracePeriod(sample.timestamp)) {
        // Device rotated or was picked up during the stillness check.
        reset();
      } else {
        // Still settling from impact; restart the stillness timer.
        _stillnessStartTimestamp = null;
      }
    } else {
      _stillnessStartTimestamp ??= sample.timestamp;
    }
  }

  /// Feeds an accelerometer reading (m/s², including gravity) into the detector.
  ///
  /// Returns the confirmed [CrashEvent] (and emits it on [onCrashDetected])
  /// on the exact sample that completes all three safety-critical checks;
  /// otherwise returns `null`.
  CrashEvent? addAccelerometerSample(
    AccelerometerSample sample, {
    bool isSimulated = false,
  }) {
    final gForce = sample.magnitudeG;

    if (_state == CrashDetectorState.monitoring) {
      // Check 1: Impact spike above ~4g.
      if (gForce > impactThresholdG) {
        _beginCandidate(sample.timestamp, gForce, isSimulated: isSimulated);
      }
      return null;
    }

    // Track peak impact force across the candidate window.
    if (gForce > _peakImpactG) {
      _peakImpactG = gForce;
    }

    final deviationFromOneG = (gForce - 1.0).abs();
    final isStill = deviationFromOneG <= stillnessAccelToleranceG;

    if (!isStill) {
      if (_isPastGracePeriod(sample.timestamp)) {
        // Significant movement detected after impact — cancel false alarm.
        reset();
      } else {
        // Rebound spike within grace period — keep candidate, reset stillness.
        _stillnessStartTimestamp = null;
      }
      return null;
    }

    _stillnessStartTimestamp ??= sample.timestamp;
    final stillnessElapsed =
        sample.timestamp.difference(_stillnessStartTimestamp!);

    // Check 3: Has the phone remained continuously still for 10 seconds?
    if (stillnessElapsed < requiredStillnessDuration) {
      return null;
    }

    // Check 1 + Check 2 verification before emitting a crash event.
    final hasImpactSpike = _peakImpactG > impactThresholdG;
    final hasSharpSpeedDrop = _speedBeforeImpactKmh > minPreImpactSpeedKmh &&
        _lowestPostImpactSpeedKmh <= nearZeroSpeedKmh;

    if (!hasImpactSpike || !hasSharpSpeedDrop) {
      // Stillness elapsed, but not all three safety checks passed.
      reset();
      return null;
    }

    final severityScore = CrashScoring.calculateScore(
      impactForceG: _peakImpactG,
      speedBeforeImpactKmh: _speedBeforeImpactKmh,
    );
    final severity = CrashScoring.classifySeverity(
      impactForceG: _peakImpactG,
      speedBeforeImpactKmh: _speedBeforeImpactKmh,
    );

    final event = CrashEvent(
      timestamp: sample.timestamp,
      severity: severity,
      severityScore: severityScore,
      impactForceG: _peakImpactG,
      speedBeforeImpactKmh: _speedBeforeImpactKmh,
      speedAfterImpactKmh: _lowestPostImpactSpeedKmh,
      stillnessDuration: stillnessElapsed,
      peakRotationRadPerSec: _peakRotationRadPerSec,
      isSimulated: _isSimulatedRun,
    );

    reset();
    _crashController.add(event);
    return event;
  }

  /// Clears any in-progress crash candidate and returns to monitoring mode.
  void reset() {
    _state = CrashDetectorState.monitoring;
    _impactTimestamp = null;
    _stillnessStartTimestamp = null;
    _peakImpactG = 0.0;
    _peakRotationRadPerSec = 0.0;
    _speedBeforeImpactKmh = 0.0;
    _lowestPostImpactSpeedKmh = double.infinity;
    _isSimulatedRun = false;
  }

  /// Releases the underlying broadcast stream controller.
  Future<void> dispose() async {
    await _crashController.close();
  }

  void _beginCandidate(
    DateTime timestamp,
    double initialGForce, {
    required bool isSimulated,
  }) {
    _state = CrashDetectorState.awaitingStillness;
    _impactTimestamp = timestamp;
    _stillnessStartTimestamp = null;
    _peakImpactG = initialGForce;
    _peakRotationRadPerSec = 0.0;
    _lowestPostImpactSpeedKmh = double.infinity;
    _isSimulatedRun = isSimulated;

    // Capture the highest speed seen in the pre-impact lookback window.
    final windowStart = timestamp.subtract(preImpactSpeedWindow);
    var maxPreImpactSpeed = 0.0;
    for (final s in _recentSpeeds) {
      if (!s.timestamp.isBefore(windowStart) &&
          !s.timestamp.isAfter(timestamp) &&
          s.speedKmh > maxPreImpactSpeed) {
        maxPreImpactSpeed = s.speedKmh;
      }
    }
    _speedBeforeImpactKmh = maxPreImpactSpeed;
  }

  bool _isPastGracePeriod(DateTime timestamp) {
    final impact = _impactTimestamp;
    if (impact == null) return true;
    return timestamp.difference(impact) > impactGracePeriod;
  }
}
