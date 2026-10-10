import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;

import '../core/database/app_database.dart';
import '../core/network/api_client.dart';
import '../core/network/api_endpoints.dart';
import '../core/network/api_exceptions.dart';
import '../features/auth/model/user_model.dart';
import '../services/storage_service.dart';

/// Auth Repository
///
/// Handles authentication operations against the Django backend.
///
/// Auth flow:
///   1. `sendOtp(phone, channel)` → sends OTP via SMS or email
///   2. `verifyOtp(phone, otpCode)` → returns JWT tokens + user data
///   3. (if new user) `completeProfile(...)` → finishes onboarding
///   4. `getCurrentUser()` → GET /auth/me/
class AuthRepository {
  AuthRepository({
    required ApiClient apiClient,
    required StorageService storageService,
    AppDatabase? database,
  }) : _apiClient = apiClient,
       _storageService = storageService,
       _database = database;
  final ApiClient _apiClient;
  final StorageService _storageService;
  final AppDatabase? _database;

  static const int maxProfilePhotoBytes = 5 * 1024 * 1024;

  // ============================================
  // OTP AUTHENTICATION
  // ============================================

  /// Send OTP to phone number or email.
  ///
  /// [identifier] – phone number (e.g. "+237600000001") or email address.
  /// [channel] – "sms" (default) or "email".
  /// Returns `true` if OTP was dispatched successfully.
  Future<bool> sendOtp(String identifier, {String channel = 'sms'}) async {
    try {
      final body = <String, dynamic>{'channel': channel};

      // If channel is email, send email; otherwise send phone
      if (channel == 'email') {
        body['email'] = identifier;
      } else {
        body['phone'] = identifier;
      }

      final response = await _apiClient.post(ApiEndpoints.sendOtp, data: body);

      return response.statusCode == 200 || response.statusCode == 201;
    } on DioException catch (e) {
      if (e.error is ApiException) throw e.error as ApiException;
      throw ApiException(message: e.message ?? 'Failed to send OTP');
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(message: e.toString());
    }
  }

  /// Sign in with phone or email and a password. No OTP.
  Future<AuthResult> loginWithPassword({
    required String identifier,
    required String password,
    required bool isEmail,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiEndpoints.passwordLogin,
        data: {
          'password': password,
          if (isEmail) 'email': identifier else 'phone': identifier,
        },
      );
      final data = response.data as Map<String, dynamic>;
      await _storageService.saveTokens(
        accessToken: data['access'] as String,
        refreshToken: data['refresh'] as String,
      );
      await _storageService.startSession();
      UserModel? user;
      if (data['user'] != null) {
        user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
        await _cacheUser(user);
      }
      return AuthResult(isNewUser: false, user: user);
    } on DioException catch (e) {
      final body = e.response?.data;
      if (body is Map && body['code'] == 'password_not_set') {
        throw const ApiException(message: 'password_not_set');
      }
      if (e.error is ApiException) throw e.error as ApiException;
      throw ApiException(message: e.message ?? 'Login failed');
    }
  }

  /// Verify OTP code and obtain JWT tokens.
  ///
  /// Backend expects `otp_code` and either `phone` or `email` field.
  /// Only send the relevant field based on authentication channel.
  /// Returns [AuthResult] with access/refresh tokens and user data.
  Future<AuthResult> verifyOtp({
    required String identifier,
    required String otpCode,
    required bool isEmail,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiEndpoints.verifyOtp,
        data: isEmail
            ? {'email': identifier, 'otp_code': otpCode}
            : {'phone': identifier, 'otp_code': otpCode},
      );

      final data = response.data as Map<String, dynamic>;

      // Persist JWT tokens until explicit logout.
      await _storageService.saveTokens(
        accessToken: data['access'] as String,
        refreshToken: data['refresh'] as String,
      );
      await _storageService.startSession();

      // Save phone number for future reference (if it was phone auth)
      if (!isEmail) {
        await _storageService.savePhoneNumber(identifier);
      }

      // Parse user if present in response
      UserModel? user;
      if (data['user'] != null) {
        user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
        await _cacheUser(user);
      }

      return AuthResult(
        isNewUser:
            data['isNewUser'] as bool? ?? data['is_new_user'] as bool? ?? false,
        user: user,
      );
    } on DioException catch (e) {
      if (e.error is ApiException) throw e.error as ApiException;
      throw ApiException(message: e.message ?? 'Failed to verify OTP');
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(message: e.toString());
    }
  }

  /// Send the verification code required for permanent account deletion.
  Future<void> requestAccountDeletion({
    required String identifier,
    required bool isEmail,
  }) async {
    try {
      await _apiClient.post<void>(
        ApiEndpoints.accountDeletionRequest,
        data: isEmail
            ? {'email': identifier, 'channel': 'email'}
            : {'phone': identifier, 'channel': 'sms'},
      );
    } on DioException catch (error) {
      if (error.error is ApiException) throw error.error as ApiException;
      throw ApiException(message: error.message ?? 'Request failed');
    }
  }

  /// Verify the code and irreversibly delete the remote account.
  Future<void> confirmAccountDeletion({
    required String identifier,
    required bool isEmail,
    required String otpCode,
  }) async {
    try {
      await _apiClient.post<void>(
        ApiEndpoints.accountDeletionConfirm,
        data: isEmail
            ? {'email': identifier, 'otp_code': otpCode}
            : {'phone': identifier, 'otp_code': otpCode},
      );
    } on DioException catch (error) {
      if (error.error is ApiException) throw error.error as ApiException;
      throw ApiException(message: error.message ?? 'Request failed');
    }
  }

  // ============================================
  // PROFILE SETUP
  // ============================================

  /// Complete profile setup after first OTP verification.
  ///
  /// Mentees require mentor_selection_mode (manual|auto). Sector chiefs
  /// provide their operating country and city instead.
  Future<UserModel> completeProfile({
    required String displayName,
    String? firstName,
    String? lastName,
    String? bio,
    String? photoUrl,
    String? mentorSelectionMode,
    String? mentorId,
    String? locality,
    String? countryCode,
    String? city,
    double? latitude,
    double? longitude,
    int? age,
    String? email,
    String? phone,
  }) async {
    try {
      final body = <String, dynamic>{'display_name': displayName};
      if (mentorSelectionMode != null && mentorSelectionMode.isNotEmpty) {
        body['mentor_selection_mode'] = mentorSelectionMode;
      }
      if (firstName != null) body['first_name'] = firstName;
      if (lastName != null) body['last_name'] = lastName;
      if (bio != null) body['bio'] = bio;
      if (photoUrl != null && photoUrl.isNotEmpty) body['photo_url'] = photoUrl;
      if (mentorId != null) body['mentor_id'] = mentorId;
      if (locality != null && locality.isNotEmpty) {
        body['locality'] = locality;
      }
      if (countryCode != null && countryCode.isNotEmpty) {
        body['country_code'] = countryCode.toUpperCase();
      }
      if (city != null && city.isNotEmpty) body['city'] = city.trim();
      if (latitude != null) body['latitude'] = latitude;
      if (longitude != null) body['longitude'] = longitude;
      if (age != null) body['age'] = age;
      if (email != null && email.trim().isNotEmpty) {
        body['email'] = email.trim().toLowerCase();
      }
      if (phone != null && phone.trim().isNotEmpty) {
        body['phone'] = phone.trim();
      }

      final response = await _apiClient.post(
        ApiEndpoints.completeProfile,
        data: body,
      );

      final user = UserModel.fromJson(response.data as Map<String, dynamic>);
      await _cacheUser(user);

      return user;
    } on DioException catch (e) {
      if (e.error is ApiException) throw e.error as ApiException;
      throw ApiException(message: e.message ?? 'Failed to complete profile');
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(message: e.toString());
    }
  }

  /// Upload a profile photo directly to Cloudflare R2 via a backend-issued
  /// signed PUT URL, then return the public URL to persist on the user profile.
  Future<String> uploadProfilePhoto({
    required Uint8List bytes,
    required String filename,
    required String mimeType,
  }) async {
    if (bytes.isEmpty) {
      throw const ValidationException(message: 'Profile photo is empty.');
    }
    if (bytes.length > maxProfilePhotoBytes) {
      throw const ValidationException(
        message: 'Profile photo must be 5MB or smaller.',
      );
    }

    // Profile photos are small and user-blocking. Use the backend relay first
    // so mobile clients do not fail on provider-specific signed PUT behavior.
    try {
      return await _uploadProfilePhotoViaBackend(
        bytes: bytes,
        filename: filename,
        mimeType: mimeType,
      );
    } on ApiException {
      rethrow;
    } catch (_) {
      // Keep the direct R2 path as a secondary route if the relay is temporarily
      // unavailable but the direct upload session can still be issued.
    }

    final initResponse = await _apiClient.post(
      ApiEndpoints.initProfilePhotoUpload,
      data: {
        'filename': filename,
        'mime_type': mimeType,
        'file_size': bytes.length,
      },
    );

    final responseData = initResponse.data as Map<String, dynamic>;
    final data = responseData['data'] is Map
        ? Map<String, dynamic>.from(responseData['data'] as Map)
        : responseData;
    final uploadUrl =
        data['upload_url'] as String? ?? data['uploadUrl'] as String? ?? '';
    final publicUrl =
        data['public_url'] as String? ?? data['publicUrl'] as String? ?? '';
    final headers = Map<String, dynamic>.from(
      data['headers'] as Map? ?? data['upload_headers'] as Map? ?? const {},
    );

    if (uploadUrl.isEmpty || publicUrl.isEmpty) {
      throw const ApiException(
        message: 'Invalid profile photo upload session.',
      );
    }

    try {
      await Dio().put<void>(
        uploadUrl,
        data: bytes,
        options: Options(
          headers: headers,
          contentType: mimeType,
          responseType: ResponseType.plain,
        ),
      );
      return publicUrl;
    } on DioException {
      return _uploadProfilePhotoViaBackend(
        bytes: bytes,
        filename: filename,
        mimeType: mimeType,
      );
    } catch (_) {
      return _uploadProfilePhotoViaBackend(
        bytes: bytes,
        filename: filename,
        mimeType: mimeType,
      );
    }
  }

  Future<String> _uploadProfilePhotoViaBackend({
    required Uint8List bytes,
    required String filename,
    required String mimeType,
  }) async {
    final response = await _apiClient.post(
      ApiEndpoints.uploadProfilePhoto,
      data: FormData.fromMap({
        'file': MultipartFile.fromBytes(
          bytes,
          filename: filename,
          contentType: DioMediaType.parse(mimeType),
        ),
      }),
      options: Options(contentType: 'multipart/form-data'),
    );

    final responseData = response.data as Map<String, dynamic>;
    final data = responseData['data'] is Map
        ? Map<String, dynamic>.from(responseData['data'] as Map)
        : responseData;
    final publicUrl =
        data['public_url'] as String? ?? data['publicUrl'] as String? ?? '';
    if (publicUrl.isEmpty) {
      throw const ApiException(message: 'Profile photo upload failed.');
    }
    return publicUrl;
  }

  // ============================================
  // CURRENT USER
  // ============================================

  /// Get current authenticated user from GET /auth/me/
  Future<UserModel?> getCurrentUser() async {
    try {
      final response = await _apiClient.get(ApiEndpoints.me);
      final user = UserModel.fromJson(response.data as Map<String, dynamic>);
      await _cacheUser(user);
      return user;
    } on UnauthorizedException {
      return null;
    } on DioException catch (e) {
      if (e.error is UnauthorizedException) return null;
      final cached = await getCachedCurrentUser();
      if (cached != null && _isOfflineLike(e.error)) return cached;
      if (e.error is ApiException) throw e.error as ApiException;
      throw ApiException(message: e.message ?? 'Failed to get user');
    } on ApiException catch (e) {
      final cached = await getCachedCurrentUser();
      if (cached != null && _isOfflineLike(e)) return cached;
      rethrow;
    }
  }

  /// Return the last known user without touching the network.
  Future<UserModel?> getCachedCurrentUser() async {
    final storedJson = await _storageService.getCurrentUserJson();
    if (storedJson != null && storedJson.isNotEmpty) {
      try {
        return UserModel.fromJson(
          jsonDecode(storedJson) as Map<String, dynamic>,
        );
      } catch (_) {
        // Fall through to the Drift cache if the lightweight cache is stale.
      }
    }

    final db = _database;
    if (db == null) return null;
    final userId = await _storageService.getUserId();
    final row = userId != null && userId.isNotEmpty
        ? await db.getCachedUser(userId)
        : await db.getLatestCachedUser();
    if (row == null) return null;
    return UserModel.fromJson(jsonDecode(row.rawJson) as Map<String, dynamic>);
  }

  /// Update current user profile via PATCH /auth/profile/
  ///
  /// Only sends non-null fields (partial update).
  Future<UserModel> updateProfile({
    String? displayName,
    String? firstName,
    String? lastName,
    String? bio,
    String? photoUrl,
    String? email,
    String? countryCode,
    String? city,
  }) async {
    final data = <String, dynamic>{};
    if (displayName != null) data['display_name'] = displayName;
    if (firstName != null) data['first_name'] = firstName;
    if (lastName != null) data['last_name'] = lastName;
    if (bio != null) data['bio'] = bio;
    if (photoUrl != null) data['photo_url'] = photoUrl;
    if (email != null) data['email'] = email;
    if (countryCode != null) {
      data['country_code'] = countryCode.trim().toUpperCase();
    }
    if (city != null) data['city'] = city.trim();

    final response = await _apiClient.patch(
      ApiEndpoints.updateProfile,
      data: data,
    );

    final user = UserModel.fromJson(response.data as Map<String, dynamic>);
    await _cacheUser(user);
    return user;
  }

  // ============================================
  // SESSION MANAGEMENT
  // ============================================

  /// Check if user is authenticated (has valid tokens in storage)
  Future<bool> isAuthenticated() async => _storageService.hasTokens();

  /// Validate session: check if session is still within 14-day window
  Future<bool> isSessionValid() async => _storageService.isSessionValid();

  /// Get remaining session days (e.g., 5, 6, 7, etc.)
  Future<int?> getRemainingSessionDays() async =>
      _storageService.getRemainingSessionDays();

  /// Refresh access token using refresh token
  /// Call when access token expires but refresh token is still valid
  Future<bool> refreshAccessToken() async {
    try {
      final refreshToken = await _storageService.getRefreshToken();
      if (refreshToken == null) {
        return false;
      }

      final response = await _apiClient.post(
        ApiEndpoints.refreshToken,
        data: {'refresh': refreshToken},
      );

      final newAccessToken = response.data['access'] as String?;
      if (newAccessToken == null) {
        return false;
      }

      // Update access token
      await _storageService.saveAccessToken(newAccessToken);
      return true;
    } on DioException catch (e) {
      if (e.error is ApiException) throw e.error as ApiException;
      return false;
    } catch (e) {
      return false;
    }
  }

  /// Logout — clear all tokens and cached data
  Future<void> logout() async {
    await _storageService.clearAll();
    await _database?.clearAllData();
  }

  /// Get stored user ID (for offline reference)
  Future<String?> getStoredUserId() async => _storageService.getUserId();

  Future<void> _cacheUser(UserModel user) async {
    await _storageService.saveUserId(user.id);
    await _storageService.saveCurrentUserJson(jsonEncode(user.toJson()));
    await _database?.upsertCachedUser(
      CachedUsersCompanion.insert(
        userId: user.id,
        rawJson: jsonEncode(user.toJson()),
        cachedAt: Value(DateTime.now()),
      ),
    );
  }

  bool _isOfflineLike(Object? error) =>
      error is NetworkException ||
      error is TimeoutException ||
      error is ServerException;
}

/// Authentication result from verify-otp
class AuthResult {
  const AuthResult({required this.isNewUser, this.user});
  final bool isNewUser;
  final UserModel? user;
}
