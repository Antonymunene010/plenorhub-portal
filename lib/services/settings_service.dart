import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Singleton service for managing app settings including theme and language
class SettingsService extends ChangeNotifier {
  static final SettingsService _instance = SettingsService._internal();
  static SettingsService get instance => _instance;
  
  SettingsService._internal();
  
  Locale _locale = const Locale('en');
  bool _isDarkMode = true;
  
  Locale get locale => _locale;
  bool get isDarkMode => _isDarkMode;
  
  /// Initialize settings from shared preferences
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final langCode = prefs.getString('language_code') ?? 'en';
    _locale = Locale(langCode);
    final savedDarkMode = prefs.getBool('dark_mode');
    if (savedDarkMode != null) {
      _isDarkMode = savedDarkMode;
    } else {
      // Auto: light mode 6AM-6PM, dark mode otherwise
      final hour = DateTime.now().hour;
      _isDarkMode = hour < 6 || hour >= 18;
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
    _isDarkMode = !_isDarkMode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('dark_mode', _isDarkMode);
    notifyListeners();
  }
  
  /// Set dark mode explicitly
  Future<void> setDarkMode(bool value) async {
    if (_isDarkMode == value) return;
    
    _isDarkMode = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('dark_mode', value);
    notifyListeners();
  }
}
