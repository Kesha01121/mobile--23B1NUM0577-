// Лаборатори 5 — Даалгавар C1. Харанхуй горимыг shared_preferences-д хадгалах.
// (Лаб 3–4-ийн SettingsProvider-ийг энэ файлаар солино.)

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Аппын тохиргоо. [prefs] өгөгдсөн бол харанхуй горимыг shared_preferences-д
/// хадгалж, дахин нээхэд сэргээнэ. prefs-гүй (Лаб 3–4-ийн тест) бол санах ойд.
class SettingsProvider extends ChangeNotifier {
  SettingsProvider([this._prefs]) {
    // TODO 3.1 _prefs?.getString(themeKey)-ээр хадгалсан утгыг ('dark' / 'light') уншиж
    //          ThemeMode.values.asNameMap()[...]-аар enum болго; олдохгүй бол ThemeMode.light.
    final saved = _prefs?.getString(themeKey);
    _themeMode = ThemeMode.values.asNameMap()[saved] ?? ThemeMode.light;
  }

  static const themeKey = 'theme_mode';

  final SharedPreferences? _prefs;
  late ThemeMode _themeMode;

  ThemeMode get themeMode => _themeMode;
  bool get isDark => _themeMode == ThemeMode.dark;

  void setDarkMode(bool value) {
    final mode = value ? ThemeMode.dark : ThemeMode.light;
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
    // TODO 3.2 _prefs?.setString(themeKey, mode.name)
    _prefs?.setString(themeKey, mode.name);
  }
}
