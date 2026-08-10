import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Storage Service
///
/// Handles secure storage of tokens and sensitive data.
class StorageService {
  StorageService({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.first_unlock,
            ),
          );
  final FlutterSecureStorage _storage;

  // Storage keys
  static const String _accessTokenKey = 'access_token';
  static const String _refreshTokenKey = 'refresh_token';
  static const String _userIdKey = 'user_id';
  static const String _currentUserJsonKey = 'current_user_json';
  static const String _phoneNumberKey = 'phone_number';
  static const String _onboardingCompleteKey = 'onboarding_complete';
  static const String _sessionCreatedAtKey = 'session_created_at';
  static const String _adminUnlockedAtKey = 'admin_unlocked_at';
  static const String _adminBiometricEnabledKey = 'admin_biometric_enabled';
  static const int _sessionDurationDays = 14;

  // ============================================
  // ACCESS TOKEN
  // ============================================

  /// Save access token
  Future<void> saveAccessToken(String token) async {
    await _storage.write(key: _accessTokenKey, value: token);
  }

  /// Get access token
  Future<String?> getAccessToken() async => _storage.read(key: _accessTokenKey);

  /// Delete access token
  Future<void> deleteAccessToken() async {
    await _storage.delete(key: _accessTokenKey);
  }

  // ============================================
  // REFRESH TOKEN
  // ============================================

  /// Save refresh token
  Future<void> saveRefreshToken(String token) async {
    await _storage.write(key: _refreshTokenKey, value: token);
  }

  /// Get refresh token
  Future<String?> getRefreshToken() async =>
      _storage.read(key: _refreshTokenKey);

  /// Delete refresh token
  Future<void> deleteRefreshToken() async {
    await _storage.delete(key: _refreshTokenKey);
  }

  // ============================================
  // TOKENS (COMBINED)
  // ============================================

  /// Save both tokens
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await Future.wait([
      saveAccessToken(accessToken),
      saveRefreshToken(refreshToken),
    ]);
  }

  /// Delete all tokens
  Future<void> deleteTokens() async {
    await Future.wait([deleteAccessToken(), deleteRefreshToken()]);
  }

  /// Check if tokens exist
  Future<bool> hasTokens() async {
    final accessToken = await getAccessToken();
    return accessToken != null && accessToken.isNotEmpty;
  }

  // ============================================
  // USER DATA
  // ============================================

  /// Save user ID
  Future<void> saveUserId(String userId) async {
    await _storage.write(key: _userIdKey, value: userId);
  }

  /// Get user ID
  Future<String?> getUserId() async => _storage.read(key: _userIdKey);

  /// Save last known current user as JSON for lightweight web/mobile fallback.
  Future<void> saveCurrentUserJson(String json) async {
    await _storage.write(key: _currentUserJsonKey, value: json);
  }

  /// Get last known current user JSON without touching the network.
  Future<String?> getCurrentUserJson() async =>
      _storage.read(key: _currentUserJsonKey);

  /// Save phone number
  Future<void> savePhoneNumber(String phone) async {
    await _storage.write(key: _phoneNumberKey, value: phone);
  }

  /// Get phone number
  Future<String?> getPhoneNumber() async => _storage.read(key: _phoneNumberKey);

  // ============================================
  // ONBOARDING
  // ============================================

  /// Mark onboarding as complete
  Future<void> setOnboardingComplete() async {
    await _storage.write(key: _onboardingCompleteKey, value: 'true');
  }

  /// Check if onboarding is complete
  Future<bool> isOnboardingComplete() async {
    final value = await _storage.read(key: _onboardingCompleteKey);
    return value == 'true';
  }

  // ============================================
  // SESSION MANAGEMENT
  // ============================================

  /// Save session creation timestamp (call when user logs in)
  Future<void> startSession() async {
    final now = DateTime.now().toIso8601String();
    await _storage.write(key: _sessionCreatedAtKey, value: now);
  }

  /// Get session creation timestamp
  Future<String?> getSessionCreatedAt() async =>
      _storage.read(key: _sessionCreatedAtKey);

  /// Check if session is still valid (within 14 days)
  Future<bool> isSessionValid() async {
    final sessionCreatedAtStr = await getSessionCreatedAt();
    if (sessionCreatedAtStr == null) return false;

    try {
      final sessionCreatedAt = DateTime.parse(sessionCreatedAtStr);
      final now = DateTime.now();
      final sessionAge = now.difference(sessionCreatedAt).inDays;
      return sessionAge < _sessionDurationDays;
    } catch (e) {
      return false;
    }
  }

  /// Get remaining session days
  Future<int?> getRemainingSessionDays() async {
    final sessionCreatedAtStr = await getSessionCreatedAt();
    if (sessionCreatedAtStr == null) return null;

    try {
      final sessionCreatedAt = DateTime.parse(sessionCreatedAtStr);
      final now = DateTime.now();
      final sessionAge = now.difference(sessionCreatedAt).inDays;
      final remaining = _sessionDurationDays - sessionAge;
      return remaining > 0 ? remaining : 0;
    } catch (e) {
      return null;
    }
  }

  /// Clear session timestamp
  Future<void> clearSession() async {
    await _storage.delete(key: _sessionCreatedAtKey);
  }

  // ============================================
  // ADMIN BIOMETRIC UNLOCK
  // ============================================

  /// Persist when the admin workspace was last unlocked on this device.
  Future<void> saveAdminUnlockedAt(DateTime at) async {
    await _storage.write(key: _adminUnlockedAtKey, value: at.toIso8601String());
  }

  /// Last admin unlock timestamp, if any.
  Future<DateTime?> getAdminUnlockedAt() async {
    final raw = await _storage.read(key: _adminUnlockedAtKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return DateTime.parse(raw);
    } catch (_) {
      return null;
    }
  }

  /// Clear admin unlock timestamp (logout / lock).
  Future<void> clearAdminUnlockedAt() async {
    await _storage.delete(key: _adminUnlockedAtKey);
  }

  /// Remember that this device was explicitly enrolled for admin biometric
  /// unlock. This is separate from the short-lived unlocked timestamp.
  Future<void> setAdminBiometricEnabled(bool enabled) async {
    if (!enabled) {
      await _storage.delete(key: _adminBiometricEnabledKey);
      return;
    }
    await _storage.write(key: _adminBiometricEnabledKey, value: 'true');
  }

  /// Whether the admin explicitly enabled biometric unlock in MentorHer.
  Future<bool> isAdminBiometricEnabled() async {
    final value = await _storage.read(key: _adminBiometricEnabledKey);
    return value == 'true';
  }

  /// Clear all stored data (for logout)
  Future<void> clearAll() async {
    await _storage.deleteAll();
  }
}
