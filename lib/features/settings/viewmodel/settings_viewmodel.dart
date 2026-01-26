import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Settings ViewModel
class SettingsViewModel extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.system;
  bool _notificationsEnabled = true;
  bool _soundEnabled = true;
  String _language = 'en';

  ThemeMode get themeMode => _themeMode;
  bool get notificationsEnabled => _notificationsEnabled;
  bool get soundEnabled => _soundEnabled;
  String get language => _language;

  void setThemeMode(ThemeMode mode) {
    _themeMode = mode;
    // TODO: Persist to storage
    notifyListeners();
  }

  void setNotificationsEnabled(bool value) {
    _notificationsEnabled = value;
    notifyListeners();
  }

  void setSoundEnabled(bool value) {
    _soundEnabled = value;
    notifyListeners();
  }

  void setLanguage(String languageCode) {
    _language = languageCode;
    notifyListeners();
  }

  Future<void> loadSettings() async {
    // TODO: Load from storage
    notifyListeners();
  }

  @override
  void dispose() {
    super.dispose();
  }
}
