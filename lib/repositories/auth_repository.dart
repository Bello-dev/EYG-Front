import '../core/network/api_client.dart';
import '../core/network/api_endpoints.dart';
import '../core/network/api_exceptions.dart';
import '../features/auth/model/user_model.dart';
import '../services/storage_service.dart';

/// Auth Repository
///
/// Handles authentication operations with Django backend.
class AuthRepository {
  final ApiClient _apiClient;
  final StorageService _storageService;

  AuthRepository({
    required ApiClient apiClient,
    required StorageService storageService,
  })  : _apiClient = apiClient,
        _storageService = storageService;

  // ============================================
  // OTP AUTHENTICATION
  // ============================================

  /// Send OTP to phone number
  ///
  /// Returns true if OTP was sent successfully.
  Future<bool> sendOtp(String phoneNumber) async {
    try {
      final response = await _apiClient.post(
        ApiEndpoints.sendOtp,
        data: {'phone': phoneNumber},
      );

      return response.statusCode == 200 || response.statusCode == 201;
    } on ApiException {
      rethrow;
    }
  }

  /// Verify OTP code
  ///
  /// Returns AuthResult with tokens and user data on success.
  Future<AuthResult> verifyOtp({
    required String phoneNumber,
    required String otpCode,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiEndpoints.verifyOtp,
        data: {
          'phone': phoneNumber,
          'otp': otpCode,
        },
      );

      final data = response.data as Map<String, dynamic>;

      // Save tokens
      await _storageService.saveTokens(
        accessToken: data['access'] as String,
        refreshToken: data['refresh'] as String,
      );

      // Save phone number
      await _storageService.savePhoneNumber(phoneNumber);

      // Parse user if available
      UserModel? user;
      if (data['user'] != null) {
        user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
        await _storageService.saveUserId(user.id);
      }

      return AuthResult(
        isNewUser: data['is_new_user'] as bool? ?? false,
        user: user,
      );
    } on ApiException {
      rethrow;
    }
  }

  // ============================================
  // PROFILE SETUP
  // ============================================

  /// Complete profile setup after OTP verification
  Future<UserModel> completeProfile({
    required String fullName,
    required String location,
    required String educationLevel,
    required String language,
    String? email,
    String? occupation,
    String? institution,
    String userType = 'mentee',
  }) async {
    try {
      final response = await _apiClient.post(
        ApiEndpoints.completeProfile,
        data: {
          'full_name': fullName,
          'location': location,
          'education_level': educationLevel,
          'language': language,
          'email': email,
          'occupation': occupation,
          'institution': institution,
          'user_type': userType,
        },
      );

      final user = UserModel.fromJson(response.data as Map<String, dynamic>);
      await _storageService.saveUserId(user.id);

      return user;
    } on ApiException {
      rethrow;
    }
  }

  // ============================================
  // CURRENT USER
  // ============================================

  /// Get current authenticated user
  Future<UserModel?> getCurrentUser() async {
    try {
      final response = await _apiClient.get(ApiEndpoints.me);
      return UserModel.fromJson(response.data as Map<String, dynamic>);
    } on UnauthorizedException {
      return null;
    } on ApiException {
      rethrow;
    }
  }

  /// Update current user profile
  Future<UserModel> updateProfile({
    String? displayName,
    String? bio,
    String? photoUrl,
  }) async {
    final data = <String, dynamic>{};
    if (displayName != null) data['display_name'] = displayName;
    if (bio != null) data['bio'] = bio;
    if (photoUrl != null) data['photo_url'] = photoUrl;

    final response = await _apiClient.patch(
      ApiEndpoints.updateProfile,
      data: data,
    );

    return UserModel.fromJson(response.data as Map<String, dynamic>);
  }

  // ============================================
  // SESSION MANAGEMENT
  // ============================================

  /// Check if user is authenticated (has valid tokens)
  Future<bool> isAuthenticated() async {
    return await _storageService.hasTokens();
  }

  /// Logout - clear all tokens and data
  Future<void> logout() async {
    await _storageService.clearAll();
  }

  /// Get stored user ID
  Future<String?> getStoredUserId() async {
    return await _storageService.getUserId();
  }
}

/// Authentication result
class AuthResult {
  final bool isNewUser;
  final UserModel? user;

  const AuthResult({
    required this.isNewUser,
    this.user,
  });
}
