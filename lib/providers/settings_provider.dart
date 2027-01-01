import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/i18n.dart';
import '../utils/theme.dart';

/// Mode clair / sombre, couleur et langue, gardés sur l'appareil.
class SettingsProvider extends ChangeNotifier {
  final SharedPreferences _preferences;
  SettingsProvider(this._preferences) {
    setAppLanguage(language);
  }

  String get language => _preferences.getString('language') ?? 'fr';

  ThemeMode get themeMode {
    final index = _preferences.getInt('themeMode') ?? 0;
    return ThemeMode.values[index.clamp(0, ThemeMode.values.length - 1)];
  }

  int get colorIndex => (_preferences.getInt('colorIndex') ?? 0)
      .clamp(0, libraryColors.length - 1);

  Color get color => libraryColors[colorIndex];

  Future<void> setThemeMode(ThemeMode mode) async {
    await _preferences.setInt('themeMode', mode.index);
    notifyListeners();
  }

  Future<void> setLanguage(String code) async {
    await _preferences.setString('language', code);
    setAppLanguage(code);
    notifyListeners();
  }

  Future<void> setColorIndex(int index) async {
    await _preferences.setInt('colorIndex', index);
    notifyListeners();
  }
}
