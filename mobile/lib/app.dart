import 'package:flutter/material.dart';

import 'core/constants.dart';
import 'screens/home_screen.dart';

class VazhiGuardApp extends StatelessWidget {
  const VazhiGuardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0369A1)),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}
