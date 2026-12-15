import 'package:flutter/material.dart';
import 'screens/onboarding_screen.dart';
import 'screens/radar_home_screen.dart';
import 'screens/tutorial_screen.dart';
import 'services/notification_service.dart';
import 'services/preferences_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Prefs.init();
  Prefs.loadTheme();
  await Notifications.init();
  runApp(const RadarApp());
}

class RadarApp extends StatelessWidget {
  const RadarApp({super.key});
  ThemeData _theme(Brightness b) {
    final cs = ColorScheme.fromSeed(seedColor: const Color(0xFF164E63), brightness: b);
    return ThemeData(
        useMaterial3: true,
        colorScheme: cs,
        scaffoldBackgroundColor: cs.surface,
        appBarTheme: AppBarTheme(centerTitle: false, scrolledUnderElevation: 0, backgroundColor: cs.surface,
            titleTextStyle: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: cs.onSurface)),
        chipTheme: const ChipThemeData(shape: StadiumBorder(), side: BorderSide.none),
        inputDecorationTheme: InputDecorationTheme(border: OutlineInputBorder(borderRadius: BorderRadius.circular(14))),
        bottomSheetTheme: const BottomSheetThemeData(showDragHandle: true,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28)))));
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<ThemeMode>(
      valueListenable: Prefs.theme,
      builder: (_, mode, __) => MaterialApp(
          title: 'Expiry Radar',
          debugShowCheckedModeBanner: false,
          theme: _theme(Brightness.light),
          darkTheme: _theme(Brightness.dark),
          themeMode: mode,
          home: !Prefs.onboarded ? const SetupScreen(firstRun: true)
              : Prefs.tutorialDone ? const RadarHomeScreen() : const TutorialScreen()));
}
