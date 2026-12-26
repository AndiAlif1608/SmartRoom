import 'package:shared_preferences/shared_preferences.dart';

class PrefsHelper {
  static const _keySetPoint = 'temperature_set_point';
  static const _keyUseFahrenheit = 'use_fahrenheit';
  static const _keyDarkMode = 'dark_mode';

  Future<void> saveSettings({
    required double setPoint,
    required bool useFahrenheit,
    required bool darkMode,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_keySetPoint, setPoint);
    await prefs.setBool(_keyUseFahrenheit, useFahrenheit);
    await prefs.setBool(_keyDarkMode, darkMode);
  }

  Future<double> getSetPoint() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_keySetPoint) ?? 28.0;
  }

  Future<bool> getUseFahrenheit() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyUseFahrenheit) ?? false;
  }

  Future<bool> getDarkMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyDarkMode) ?? false;
  }
}
