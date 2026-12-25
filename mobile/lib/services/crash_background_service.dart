import 'dart:async';
import 'dart:ui';

import 'package:flutter_background_service/flutter_background_service.dart';

import '../models/crash_event.dart';
import '../models/sensor_sample.dart';
import 'crash_detector.dart';
import 'sensor_data_source.dart';

/// Background service orchestrating accelerometer, gyroscope, and speed
/// monitoring through [CrashDetector].
///
/// Exposes:
/// - [crashEvents] broadcast stream of confirmed [CrashEvent]s.
/// - [simulateCrash] helper to trigger and return a [CrashEvent] without
///   real sensors (test/simulation mode).
/// - [initializeBackgroundService] / [startBackgroundService] hooks for
///   running sensor monitoring in a background isolate on Android/iOS.
class CrashBackgroundService {
  CrashBackgroundService({
    SensorDataSource? dataSource,
    CrashDetector? detector,
  })  : _dataSource = dataSource ?? HardwareSensorDataSource(),
        _detector = detector ?? CrashDetector();

  static const String crashEventChannel = 'crash_detected';
  static const String stopServiceChannel = 'stop_service';

  final SensorDataSource _dataSource;
  final CrashDetector _detector;

  StreamSubscription<AccelerometerSample>? _accelSub;
  StreamSubscription<GyroscopeSample>? _gyroSub;
  StreamSubscription<SpeedSample>? _speedSub;
  bool _isRunning = false;

  /// Stream of confirmed crash events containing timestamp and severity.
  Stream<CrashEvent> get crashEvents => _detector.onCrashDetected;

  /// Whether the service is currently subscribed to sensor streams.
  bool get isRunning => _isRunning;

  /// Starts reading accelerometer, gyroscope, and speed streams.
  void startMonitoring() {
    if (_isRunning) return;
    _isRunning = true;

    _speedSub = _dataSource.speedStream.listen(_detector.addSpeedSample);
    _gyroSub = _dataSource.gyroscopeStream.listen(_detector.addGyroscopeSample);
    _accelSub = _dataSource.accelerometerStream.listen(
      (sample) => _detector.addAccelerometerSample(
        sample,
        isSimulated: _dataSource.isSimulated,
      ),
    );
  }

  /// Stops reading sensor streams and resets any pending crash candidate.
  Future<void> stopMonitoring() async {
    _isRunning = false;
    await _accelSub?.cancel();
    await _gyroSub?.cancel();
    await _speedSub?.cancel();
    _accelSub = null;
    _gyroSub = null;
    _speedSub = null;
    _detector.reset();
  }

  /// Runs a full simulated crash through [CrashDetector] without real sensors
  /// and returns the resulting [CrashEvent] with timestamp and severity score.
  Future<CrashEvent> simulateCrash({
    double impactForceG = 6.5,
    double speedBeforeImpactKmh = 48.0,
    double speedAfterImpactKmh = 0.0,
    double peakRotationRadPerSec = 4.2,
    Duration stillnessDuration = const Duration(seconds: 10),
    DateTime? startTime,
  }) async {
    final simulator = SimulatedSensorDataSource(
      impactForceG: impactForceG,
      speedBeforeImpactKmh: speedBeforeImpactKmh,
      speedAfterImpactKmh: speedAfterImpactKmh,
      peakRotationRadPerSec: peakRotationRadPerSec,
      stillnessDuration: stillnessDuration,
      startTime: startTime,
    );
    final simDetector = CrashDetector();

    final completer = Completer<CrashEvent>();
    final crashSub = simDetector.onCrashDetected.listen((event) {
      if (!completer.isCompleted) {
        completer.complete(event);
      }
    });

    final speedSub = simulator.speedStream.listen(simDetector.addSpeedSample);
    final gyroSub =
        simulator.gyroscopeStream.listen(simDetector.addGyroscopeSample);
    final accelSub = simulator.accelerometerStream.listen(
      (sample) => simDetector.addAccelerometerSample(
        sample,
        isSimulated: true,
      ),
    );

    try {
      simulator.emitSimulatedCrash();
      return await completer.future.timeout(
        const Duration(seconds: 2),
        onTimeout: () => throw StateError(
          'Simulated inputs did not satisfy all three crash conditions.',
        ),
      );
    } finally {
      await Future.wait([
        crashSub.cancel(),
        speedSub.cancel(),
        gyroSub.cancel(),
        accelSub.cancel(),
        simulator.dispose(),
        simDetector.dispose(),
      ]);
    }
  }

  /// Releases stream controllers and subscriptions held by this service.
  Future<void> dispose() async {
    await stopMonitoring();
    await _detector.dispose();
  }

  /// Configures the platform background service isolate for Android and iOS.
  static Future<void> initializeBackgroundService() async {
    final service = FlutterBackgroundService();
    await service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: _onBackgroundStart,
        autoStart: false,
        isForegroundMode: true,
        notificationChannelId: 'vazhiguard_crash_detection',
        initialNotificationTitle: 'VazhiGuard Active',
        initialNotificationContent: 'Monitoring sensors for crash detection',
      ),
      iosConfiguration: IosConfiguration(
        autoStart: false,
        onForeground: _onBackgroundStart,
        onBackground: _onIosBackground,
      ),
    );
  }

  /// Starts the configured background service isolate.
  static Future<bool> startBackgroundService() async {
    final service = FlutterBackgroundService();
    return service.startService();
  }
}

@pragma('vm:entry-point')
Future<bool> _onIosBackground(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();
  return true;
}

@pragma('vm:entry-point')
Future<void> _onBackgroundStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();

  final crashService = CrashBackgroundService();
  final eventSub = crashService.crashEvents.listen((event) {
    service.invoke(CrashBackgroundService.crashEventChannel, event.toJson());
  });

  service.on(CrashBackgroundService.stopServiceChannel).listen((_) async {
    await eventSub.cancel();
    await crashService.dispose();
    await service.stopSelf();
  });

  crashService.startMonitoring();
}
