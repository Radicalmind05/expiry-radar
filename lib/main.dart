import 'package:flutter/material.dart';
import 'screens/onboarding_screen.dart';
import 'screens/radar_home_screen.dart';
import 'services/preferences_service.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Prefs.init();
  await Notifications.init();
  runApp(const RadarApp());
}

class RadarApp extends StatelessWidget {
  const RadarApp({super.key});
  ThemeData _theme(Brightness b) => ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF164E63), brightness: b));
  @override
  Widget build(BuildContext context) => MaterialApp(
      title: 'Expiry Radar',
      debugShowCheckedModeBanner: false,
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      home: Prefs.onboarded ? const RadarHomeScreen() : const SetupScreen(firstRun: true));
}
