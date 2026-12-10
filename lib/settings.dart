import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// User settings, saved on the device between launches.
class AppSettings extends ChangeNotifier {
  AppSettings._(this._prefs, this._themeMode);

  static const _themeKey = 'theme_mode';

  final SharedPreferences _prefs;
  ThemeMode _themeMode;

  static Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    // Only light and dark are offered; anything else means dark.
    final mode = prefs.getString(_themeKey) == ThemeMode.light.name
        ? ThemeMode.light
        : ThemeMode.dark;
    return AppSettings._(prefs, mode);
  }

  ThemeMode get themeMode => _themeMode;

  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
    await _prefs.setString(_themeKey, mode.name);
  }
}
