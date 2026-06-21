// Ported from src/context/ThemeContext.tsx
// React Context + useState -> ChangeNotifier (provider package).
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../design/tokens.dart';

enum AppThemeMode { system, light, dark }

class ThemeProvider extends ChangeNotifier {
  static const _storageKey = '@lynk/themeMode';

  AppThemeMode _mode = AppThemeMode.system;
  AppThemeMode get mode => _mode;

  /// System brightness, kept in sync from the widget tree.
  Brightness _systemBrightness = Brightness.light;

  ThemeProvider() {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_storageKey);
    if (saved != null) {
      _mode = AppThemeMode.values.firstWhere(
        (m) => m.name == saved,
        orElse: () => AppThemeMode.system,
      );
      notifyListeners();
    }
  }

  void setSystemBrightness(Brightness b) {
    if (b != _systemBrightness) {
      _systemBrightness = b;
      notifyListeners();
    }
  }

  Future<void> setMode(AppThemeMode next) async {
    _mode = next;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, next.name);
  }

  bool get isDark =>
      _mode == AppThemeMode.dark ||
      (_mode == AppThemeMode.system && _systemBrightness == Brightness.dark);

  AppColors get colors => isDark ? AppColors.dark : AppColors.light;
}
