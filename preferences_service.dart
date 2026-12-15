import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Prefs {
  static late SharedPreferences p;
  static Future<void> init() async => p = await SharedPreferences.getInstance();
  static final theme = ValueNotifier<ThemeMode>(ThemeMode.system);
  static void loadTheme() => theme.value = ThemeMode.values.byName(p.getString('theme') ?? 'system');
  static Future<void> setTheme(ThemeMode m) async {
    await p.setString('theme', m.name);
    theme.value = m;
  }
  static bool get tutorialDone => p.getBool('tutorial_done') ?? false;
  static bool get onboarded => p.getBool('onboarded') ?? false;
  static bool get noFridge => p.getBool('no_fridge') ?? false;
  static bool get warm => p.getBool('warm') ?? true;
  static bool get dmy => p.getBool('dmy') ?? true;
  static String get currency => p.getString('currency') ?? '₹';
}
