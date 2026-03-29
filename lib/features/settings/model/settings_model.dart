import 'package:flutter/material.dart';

/// Settings Model
///
/// Plain data class representing user settings/preferences.
class SettingsModel {
  /// User profile info
  final String userName;
  final String userLocation;
  final String userPhone;
  final String userEmail;
  final String userRegion;
  final String? userPhotoUrl;

  /// Certification
  final bool isCertified;
  final String? certificateUrl;

  /// App preferences
  final bool darkMode;
  final bool pushNotifications;
  final bool offlineDownloads;
  final String language;

  /// App info
  final String appVersion;

  /// Creates a settings model
  const SettingsModel({
    required this.userName,
    required this.userLocation,
    required this.userPhone,
    required this.userEmail,
    required this.userRegion,
    this.userPhotoUrl,
    this.isCertified = false,
    this.certificateUrl,
    this.darkMode = false,
    this.pushNotifications = true,
    this.offlineDownloads = true,
    this.language = 'English',
    this.appVersion = '1.0.2',
  });

  /// Creates default/empty settings
  factory SettingsModel.defaults() {
    return const SettingsModel(
      userName: '',
      userLocation: '',
      userPhone: '',
      userEmail: '',
      userRegion: '',
    );
  }

  /// Creates settings from JSON map
  factory SettingsModel.fromJson(Map<String, dynamic> json) {
    return SettingsModel(
      userName: json['userName'] as String? ?? '',
      userLocation: json['userLocation'] as String? ?? '',
      userPhone: json['userPhone'] as String? ?? '',
      userEmail: json['userEmail'] as String? ?? '',
      userRegion: json['userRegion'] as String? ?? '',
      userPhotoUrl: json['userPhotoUrl'] as String?,
      isCertified: json['isCertified'] as bool? ?? false,
      certificateUrl: json['certificateUrl'] as String?,
      darkMode: json['darkMode'] as bool? ?? false,
      pushNotifications: json['pushNotifications'] as bool? ?? true,
      offlineDownloads: json['offlineDownloads'] as bool? ?? true,
      language: json['language'] as String? ?? 'English',
      appVersion: json['appVersion'] as String? ?? '1.0.2',
    );
  }

  /// Converts settings to JSON map
  Map<String, dynamic> toJson() {
    return {
      'userName': userName,
      'userLocation': userLocation,
      'userPhone': userPhone,
      'userEmail': userEmail,
      'userRegion': userRegion,
      'userPhotoUrl': userPhotoUrl,
      'isCertified': isCertified,
      'certificateUrl': certificateUrl,
      'darkMode': darkMode,
      'pushNotifications': pushNotifications,
      'offlineDownloads': offlineDownloads,
      'language': language,
      'appVersion': appVersion,
    };
  }

  /// Creates a copy with optional overrides
  SettingsModel copyWith({
    String? userName,
    String? userLocation,
    String? userPhone,
    String? userEmail,
    String? userRegion,
    String? userPhotoUrl,
    bool? isCertified,
    String? certificateUrl,
    bool? darkMode,
    bool? pushNotifications,
    bool? offlineDownloads,
    String? language,
    String? appVersion,
  }) {
    return SettingsModel(
      userName: userName ?? this.userName,
      userLocation: userLocation ?? this.userLocation,
      userPhone: userPhone ?? this.userPhone,
      userEmail: userEmail ?? this.userEmail,
      userRegion: userRegion ?? this.userRegion,
      userPhotoUrl: userPhotoUrl ?? this.userPhotoUrl,
      isCertified: isCertified ?? this.isCertified,
      certificateUrl: certificateUrl ?? this.certificateUrl,
      darkMode: darkMode ?? this.darkMode,
      pushNotifications: pushNotifications ?? this.pushNotifications,
      offlineDownloads: offlineDownloads ?? this.offlineDownloads,
      language: language ?? this.language,
      appVersion: appVersion ?? this.appVersion,
    );
  }

  /// Get the user's initial (first letter of name)
  String get userInitial {
    if (userName.isEmpty) return '?';
    return userName[0].toUpperCase();
  }

  /// Get the language code from display name
  String get languageCode {
    switch (language) {
      case 'French':
        return 'fr';
      case 'English':
      default:
        return 'en';
    }
  }

  /// Get display language from code
  static String languageDisplayName(String code) {
    switch (code) {
      case 'fr':
        return 'French';
      case 'en':
      default:
        return 'English';
    }
  }

  /// Get ThemeMode from darkMode flag
  ThemeMode get themeMode => darkMode ? ThemeMode.dark : ThemeMode.light;

  @override
  String toString() =>
      'SettingsModel(userName: $userName, email: $userEmail, language: $language)';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SettingsModel &&
        other.userName == userName &&
        other.userEmail == userEmail &&
        other.userPhone == userPhone &&
        other.darkMode == darkMode &&
        other.pushNotifications == pushNotifications &&
        other.offlineDownloads == offlineDownloads &&
        other.language == language;
  }

  @override
  int get hashCode =>
      userName.hashCode ^
      userEmail.hashCode ^
      darkMode.hashCode ^
      language.hashCode;
}
