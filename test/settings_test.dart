import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:led_control_app/settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('theme defaults to dark', () async {
    SharedPreferences.setMockInitialValues({});
    final settings = await AppSettings.load();
    expect(settings.themeMode, ThemeMode.dark);
  });

  test('an old "system" choice falls back to dark', () async {
    SharedPreferences.setMockInitialValues({'theme_mode': 'system'});
    final settings = await AppSettings.load();
    expect(settings.themeMode, ThemeMode.dark);
  });

  test('theme choice is saved between launches', () async {
    SharedPreferences.setMockInitialValues({});
    final settings = await AppSettings.load();
    await settings.setThemeMode(ThemeMode.light);

    final reloaded = await AppSettings.load();
    expect(reloaded.themeMode, ThemeMode.light);
  });
}
