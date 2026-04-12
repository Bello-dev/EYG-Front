import 'package:flutter/material.dart';

import '../model/settings_model.dart';

/// Settings ViewModel
///
/// Manages settings state and user interactions for the settings screen.
/// Follows the same MVVM pattern as AuthViewModel.
class SettingsViewModel extends ChangeNotifier {
  // ============================================
  // STATE
  // ============================================

  SettingsState _state = SettingsState.initial;
  SettingsModel _settings = const SettingsModel(
    userName: 'Akono Marie',
    userLocation: 'Douala, Cameroon',
    userPhone: '+237 677 123 456',
    userEmail: 'marie.akono@mentorher.cm',
    userRegion: 'Douala, Littoral',
    isCertified: true,
  );
  String? _errorMessage;
  bool _isLoading = false;

  // ============================================
  // GETTERS
  // ============================================

  /// Current settings state
  SettingsState get state => _state;

  /// Current settings data
  SettingsModel get settings => _settings;

  /// Error message if any
  String? get errorMessage => _errorMessage;

  /// Loading state
  bool get isLoading => _isLoading;

  // ── Profile getters ──
  String get userName => _settings.userName;
  String get userLocation => _settings.userLocation;
  String get userPhone => _settings.userPhone;
  String get userEmail => _settings.userEmail;
  String get userRegion => _settings.userRegion;
  String? get userPhotoUrl => _settings.userPhotoUrl;
  bool get isCertified => _settings.isCertified;
  String get userInitial => _settings.userInitial;

  // ── Preference getters ──
  bool get darkMode => _settings.darkMode;
  bool get pushNotifications => _settings.pushNotifications;
  bool get offlineDownloads => _settings.offlineDownloads;
  String get language => _settings.language;
  ThemeMode get themeMode => _settings.themeMode;

  // ── App info ──
  String get appVersion => _settings.appVersion;

  // ============================================
  // INITIALIZATION
  // ============================================

  /// Load settings from storage/API
  Future<void> loadSettings() async {
    _state = SettingsState.loading;
    _isLoading = true;
    notifyListeners();

    try {
      // TODO: Load from actual storage/API
      await Future.delayed(const Duration(milliseconds: 300));

      // For now, using the default mock data already set
      _state = SettingsState.loaded;
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load settings';
      _state = SettingsState.error;
      _isLoading = false;
      notifyListeners();
    }
  }

  // ============================================
  // PREFERENCE ACTIONS
  // ============================================

  /// Toggle dark mode
  void setDarkMode(bool value) {
    _settings = _settings.copyWith(darkMode: value);
    // TODO: Persist to storage
    notifyListeners();
  }

  /// Toggle push notifications
  void setPushNotifications(bool value) {
    _settings = _settings.copyWith(pushNotifications: value);
    // TODO: Persist to storage
    notifyListeners();
  }

  /// Toggle offline downloads
  void setOfflineDownloads(bool value) {
    _settings = _settings.copyWith(offlineDownloads: value);
    // TODO: Persist to storage
    notifyListeners();
  }

  /// Set language
  void setLanguage(String languageDisplayName) {
    _settings = _settings.copyWith(language: languageDisplayName);
    // TODO: Persist to storage and update app locale
    notifyListeners();
  }

  /// Set theme mode (convenience wrapper)
  void setThemeMode(ThemeMode mode) {
    _settings = _settings.copyWith(darkMode: mode == ThemeMode.dark);
    // TODO: Persist to storage
    notifyListeners();
  }

  // ============================================
  // PROFILE ACTIONS
  // ============================================

  /// Update user name
  void updateUserName(String name) {
    _settings = _settings.copyWith(userName: name);
    notifyListeners();
  }

  /// Update user phone
  void updateUserPhone(String phone) {
    _settings = _settings.copyWith(userPhone: phone);
    notifyListeners();
  }

  /// Update user email
  void updateUserEmail(String email) {
    _settings = _settings.copyWith(userEmail: email);
    notifyListeners();
  }

  /// Update user location
  void updateUserLocation(String location, String region) {
    _settings = _settings.copyWith(
      userLocation: location,
      userRegion: region,
    );
    notifyListeners();
  }

  /// Update user photo URL
  void updateUserPhoto(String photoUrl) {
    _settings = _settings.copyWith(userPhotoUrl: photoUrl);
    notifyListeners();
  }

  // ============================================
  // CERTIFICATE ACTIONS
  // ============================================

  /// Download certificate
  Future<bool> downloadCertificate() async {
    _isLoading = true;
    notifyListeners();

    try {
      // TODO: Implement actual certificate download
      await Future.delayed(const Duration(seconds: 1));

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to download certificate';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // ============================================
  // ACCOUNT ACTIONS
  // ============================================

  /// Change password
  Future<bool> changePassword(String currentPassword, String newPassword) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // TODO: Implement actual password change logic
      await Future.delayed(const Duration(seconds: 1));

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to change password. Please try again.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Log out user
  Future<bool> logOut() async {
    _isLoading = true;
    notifyListeners();

    try {
      // TODO: Implement actual logout logic (clear tokens, etc.)
      await Future.delayed(const Duration(milliseconds: 500));

      _settings = SettingsModel.defaults();
      _state = SettingsState.initial;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to log out';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // ============================================
  // HELPERS
  // ============================================

  /// Clear error message
  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  /// Update the entire settings model (e.g. from API response)
  void updateSettings(SettingsModel newSettings) {
    _settings = newSettings;
    _state = SettingsState.loaded;
    notifyListeners();
  }

}

/// Settings state enumeration
enum SettingsState {
  initial,
  loading,
  loaded,
  error,
}
