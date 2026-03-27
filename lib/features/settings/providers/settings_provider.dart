import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../model/settings_model.dart';

/// Settings State
class SettingsUIState {
  final SettingsState state;
  final SettingsModel settings;
  final String? errorMessage;
  final bool isLoading;

  const SettingsUIState({
    this.state = SettingsState.initial,
    this.settings = const SettingsModel(
      userName: 'Akono Marie',
      userLocation: 'Douala, Cameroon',
      userPhone: '+237 677 123 456',
      userEmail: 'marie.akono@mentorher.cm',
      userRegion: 'Douala, Littoral',
      isCertified: true,
    ),
    this.errorMessage,
    this.isLoading = false,
  });

  SettingsUIState copyWith({
    SettingsState? state,
    SettingsModel? settings,
    String? errorMessage,
    bool? isLoading,
  }) {
    return SettingsUIState(
      state: state ?? this.state,
      settings: settings ?? this.settings,
      errorMessage: errorMessage,
      isLoading: isLoading ?? this.isLoading,
    );
  }

  // Convenience getters for profile
  String get userName => settings.userName;
  String get userLocation => settings.userLocation;
  String get userPhone => settings.userPhone;
  String get userEmail => settings.userEmail;
  String get userRegion => settings.userRegion;
  String? get userPhotoUrl => settings.userPhotoUrl;
  bool get isCertified => settings.isCertified;
  String get userInitial => settings.userInitial;

  // Convenience getters for preferences
  bool get darkMode => settings.darkMode;
  bool get pushNotifications => settings.pushNotifications;
  bool get offlineDownloads => settings.offlineDownloads;
  String get language => settings.language;
  ThemeMode get themeMode => settings.themeMode;

  // App info
  String get appVersion => settings.appVersion;
}

/// Settings Notifier
class SettingsNotifier extends StateNotifier<SettingsUIState> {
  SettingsNotifier() : super(const SettingsUIState());

  /// Load settings from storage/API
  Future<void> loadSettings() async {
    state = state.copyWith(
      state: SettingsState.loading,
      isLoading: true,
      errorMessage: null,
    );

    try {
      // TODO: Load from actual storage/API
      await Future.delayed(const Duration(milliseconds: 300));

      state = state.copyWith(
        state: SettingsState.loaded,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        errorMessage: 'Failed to load settings',
        state: SettingsState.error,
        isLoading: false,
      );
    }
  }

  /// Toggle dark mode
  void setDarkMode(bool value) {
    state = state.copyWith(
      settings: state.settings.copyWith(darkMode: value),
    );
    // TODO: Persist to storage
  }

  /// Toggle push notifications
  void setPushNotifications(bool value) {
    state = state.copyWith(
      settings: state.settings.copyWith(pushNotifications: value),
    );
    // TODO: Persist to storage
  }

  /// Toggle offline downloads
  void setOfflineDownloads(bool value) {
    state = state.copyWith(
      settings: state.settings.copyWith(offlineDownloads: value),
    );
    // TODO: Persist to storage
  }

  /// Set language
  void setLanguage(String languageDisplayName) {
    state = state.copyWith(
      settings: state.settings.copyWith(language: languageDisplayName),
    );
    // TODO: Persist to storage and update app locale
  }

  /// Set theme mode (convenience wrapper)
  void setThemeMode(ThemeMode mode) {
    state = state.copyWith(
      settings: state.settings.copyWith(darkMode: mode == ThemeMode.dark),
    );
    // TODO: Persist to storage
  }

  /// Update user name
  void updateUserName(String name) {
    state = state.copyWith(
      settings: state.settings.copyWith(userName: name),
    );
  }

  /// Update user phone
  void updateUserPhone(String phone) {
    state = state.copyWith(
      settings: state.settings.copyWith(userPhone: phone),
    );
  }

  /// Update user email
  void updateUserEmail(String email) {
    state = state.copyWith(
      settings: state.settings.copyWith(userEmail: email),
    );
  }

  /// Update user location
  void updateUserLocation(String location, String region) {
    state = state.copyWith(
      settings: state.settings.copyWith(
        userLocation: location,
        userRegion: region,
      ),
    );
  }

  /// Update user photo URL
  void updateUserPhoto(String photoUrl) {
    state = state.copyWith(
      settings: state.settings.copyWith(userPhotoUrl: photoUrl),
    );
  }

  /// Download certificate
  Future<bool> downloadCertificate() async {
    state = state.copyWith(isLoading: true);

    try {
      // TODO: Implement actual certificate download
      await Future.delayed(const Duration(seconds: 1));

      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(
        errorMessage: 'Failed to download certificate',
        isLoading: false,
      );
      return false;
    }
  }

  /// Change password
  Future<bool> changePassword(String currentPassword, String newPassword) async {
    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
    );

    try {
      // TODO: Implement actual password change logic
      await Future.delayed(const Duration(seconds: 1));

      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(
        errorMessage: 'Failed to change password. Please try again.',
        isLoading: false,
      );
      return false;
    }
  }

  /// Log out user
  Future<bool> logout() async {
    state = state.copyWith(isLoading: true);

    try {
      // TODO: Implement actual logout logic (clear tokens, etc.)
      await Future.delayed(const Duration(milliseconds: 500));

      state = state.copyWith(
        settings: SettingsModel.defaults(),
        state: SettingsState.initial,
        isLoading: false,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        errorMessage: 'Failed to log out',
        isLoading: false,
      );
      return false;
    }
  }

  /// Clear error message
  void clearError() {
    if (state.errorMessage != null) {
      state = state.copyWith(errorMessage: null);
    }
  }

  /// Update the entire settings model (e.g. from API response)
  void updateSettings(SettingsModel newSettings) {
    state = state.copyWith(
      settings: newSettings,
      state: SettingsState.loaded,
    );
  }
}

/// Settings Provider
final settingsProvider =
    StateNotifierProvider<SettingsNotifier, SettingsUIState>((ref) {
  return SettingsNotifier();
});

/// Auth State Provider (for logout functionality)
final authStateProvider =
    StateNotifierProvider<AuthStateNotifier, AuthState>((ref) {
  return AuthStateNotifier(ref);
});

class AuthState {
  final bool isLoggedIn;

  const AuthState({this.isLoggedIn = true});

  AuthState copyWith({bool? isLoggedIn}) {
    return AuthState(isLoggedIn: isLoggedIn ?? this.isLoggedIn);
  }
}

class AuthStateNotifier extends StateNotifier<AuthState> {
  final Ref ref;

  AuthStateNotifier(this.ref) : super(const AuthState());

  Future<void> logout() async {
    // Clear settings when logging out
    await ref.read(settingsProvider.notifier).logout();
    state = state.copyWith(isLoggedIn: false);
  }
}

/// Settings state enumeration
enum SettingsState {
  initial,
  loading,
  loaded,
  error,
}
