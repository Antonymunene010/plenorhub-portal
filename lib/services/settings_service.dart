import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Singleton service for managing app settings including theme and language
class SettingsService extends ChangeNotifier {
  static final SettingsService _instance = SettingsService._internal();
  static SettingsService get instance => _instance;
  
  SettingsService._internal();
  
  Locale _locale = const Locale('en');
  ThemeMode _themeMode = ThemeMode.system;
  static const String _themeKey = 'theme_mode';
  static const String _legacyDarkModeKey = 'dark_mode';
  
  Locale get locale => _locale;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  ThemeMode get themeMode => _themeMode;
  
  /// Initialize settings from shared preferences
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final langCode = prefs.getString('language_code') ?? 'en';
    _locale = Locale(langCode);
    final savedThemeMode = prefs.getString(_themeKey);
    if (savedThemeMode != null) {
      _themeMode = switch (savedThemeMode) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };
    } else {
      final savedDarkMode = prefs.getBool(_legacyDarkModeKey);
      if (savedDarkMode != null) {
        _themeMode = savedDarkMode ? ThemeMode.dark : ThemeMode.light;
        await prefs.setString(_themeKey, savedDarkMode ? 'dark' : 'light');
      } else {
        _themeMode = ThemeMode.system;
        await prefs.setString(_themeKey, 'system');
      }
    }
    notifyListeners();
  }
  
  /// Set the app language
  Future<void> setLanguage(String languageCode) async {
    if (_locale.languageCode == languageCode) return;
    
    _locale = Locale(languageCode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('language_code', languageCode);
    notifyListeners();
  }
  
  /// Toggle between light and dark mode
  Future<void> toggleTheme() async {
    final nextMode = switch (_themeMode) {
      ThemeMode.system => ThemeMode.light,
      ThemeMode.light => ThemeMode.dark,
      ThemeMode.dark => ThemeMode.system,
    };
    await setThemeMode(nextMode);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    final prefs = await SharedPreferences.getInstance();
    final value = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await prefs.setString(_themeKey, value);
    await prefs.remove(_legacyDarkModeKey);
    notifyListeners();
  }
  
  /// Set dark mode explicitly
  Future<void> setDarkMode(bool value) async {
    await setThemeMode(value ? ThemeMode.dark : ThemeMode.light);
  }
}
