import 'package:flutter/material.dart';

/// Аппын тохиргоо. Лаб 2-т ShopLiteApp → HomeShell → ProfileScreen гэж
/// параметрээр дамжуулж байсан харанхуй горимыг энд шилжүүлэв.
class SettingsProvider extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.light;

  ThemeMode get themeMode => _themeMode;
  bool get isDark => _themeMode == ThemeMode.dark;

  void setDarkMode(bool value) {
    final mode = value ? ThemeMode.dark : ThemeMode.light;
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
  }
}
