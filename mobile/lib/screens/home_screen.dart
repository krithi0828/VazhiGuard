import 'dart:async';

import 'package:flutter/material.dart';

import '../services/crash_background_service.dart';
import '../services/sos_api_service.dart';
import '../models/crash_event.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final CrashBackgroundService _crashService =
      CrashBackgroundService();

  bool _isMonitoring = false;
  bool _emergencyPending = false;
  bool _isSendingSOS = false;

  int _countdown = 15;

  Timer? _countdownTimer;
  StreamSubscription<CrashEvent>? _crashSubscription;

  @override
  void initState() {
    super.initState();

    _crashSubscription =
        _crashService.crashEvents.listen(_onCrashDetected);
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _crashSubscription?.cancel();
    super.dispose();
  }

  void _startMonitoring() {
    _crashService.startMonitoring();

    setState(() {
      _isMonitoring = true;
    });
  }

  Future<void> _stopMonitoring() async {
    await _crashService.stopMonitoring();

    setState(() {
      _isMonitoring = false;
    });
  }

  void _onCrashDetected(CrashEvent event) {
    if (_emergencyPending || _isSendingSOS) {
      return;
    }

    setState(() {
      _emergencyPending = true;
      _countdown = 15;
    });

    _countdownTimer?.cancel();

    _countdownTimer = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        if (_countdown > 1) {
          setState(() {
            _countdown--;
          });
        } else {
          timer.cancel();

          setState(() {
            _emergencyPending = false;
            _countdown = 0;
          });

          _sendSOS(
            message:
                'Automatic crash emergency detected by VazhiGuard',
          );
        }
      },
    );
  }

  void _cancelEmergency() {
    _countdownTimer?.cancel();

    setState(() {
      _emergencyPending = false;
      _countdown = 15;
    });
  }

  void _simulateCrash() {
    if (_emergencyPending || _isSendingSOS) {
      return;
    }

    _crashService.simulateCrash();
  }

  Future<void> _sendManualSOS() async {
    await _sendSOS(
      message: 'Manual SOS emergency from VazhiGuard mobile app',
    );
  }

  Future<void> _sendSOS({required String message}) async {
    if (_isSendingSOS) return;

    setState(() {
      _isSendingSOS = true;
    });

    final success = await SosApiService.sendSOS(
      message: message,
    );

    if (!mounted) return;

    setState(() {
      _isSendingSOS = false;
    });

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(success ? 'SOS Sent' : 'SOS Failed'),
          content: Text(
            success
                ? 'VazhiGuard backend received the SOS request.'
                : 'Could not connect to the VazhiGuard backend.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('VazhiGuard'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.shield,
                  size: 90,
                  color: Colors.blue,
                ),
                const SizedBox(height: 16),

                const Text(
                  'Road Safety Emergency System',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 24),

                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Icon(
                          _isMonitoring
                              ? Icons.sensors
                              : Icons.sensors_off,
                          size: 45,
                          color: _isMonitoring
                              ? Colors.green
                              : Colors.grey,
                        ),
                        const SizedBox(height: 12),

                        Text(
                          _isMonitoring
                              ? 'Crash Monitoring Active'
                              : 'Crash Monitoring Inactive',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),

                        ElevatedButton(
                          onPressed: _isMonitoring
                              ? _stopMonitoring
                              : _startMonitoring,
                          child: Text(
                            _isMonitoring
                                ? 'STOP MONITORING'
                                : 'START MONITORING',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                if (_emergencyPending)
                  Card(
                    color: Colors.red.shade100,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.warning_rounded,
                            size: 50,
                            color: Colors.red,
                          ),
                          const SizedBox(height: 12),

                          const Text(
                            'CRASH DETECTED!',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.red,
                            ),
                          ),
                          const SizedBox(height: 12),

                          Text(
                            'SOS will be sent in $_countdown seconds',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 18),
                          ),
                          const SizedBox(height: 20),

                          ElevatedButton(
                            onPressed: _cancelEmergency,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              foregroundColor: Colors.white,
                            ),
                            child: const Text("I'M OK - CANCEL"),
                          ),
                        ],
                      ),
                    ),
                  ),

                const SizedBox(height: 20),

                ElevatedButton.icon(
                  onPressed: _isSendingSOS
                      ? null
                      : _sendManualSOS,
                  icon: const Icon(Icons.sos),
                  label: const Text('SOS EMERGENCY'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.all(18),
                    textStyle: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                ElevatedButton.icon(
                  onPressed: _isSendingSOS || _emergencyPending
                      ? null
                      : _simulateCrash,
                  icon: const Icon(Icons.warning),
                  label: const Text('TEST CRASH'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.all(18),
                  ),
                ),

                const SizedBox(height: 12),

                const Text(
                  'TEST CRASH triggers a simulated crash alert '
                  'for testing. It does not represent a real accident.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),

                if (_isSendingSOS)
                  const Padding(
                    padding: EdgeInsets.all(20),
                    child: Center(
                      child: CircularProgressIndicator(),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}