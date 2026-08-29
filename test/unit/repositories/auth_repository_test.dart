import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omundu/core/network/api_client.dart';
import 'package:omundu/core/network/api_exceptions.dart';
import 'package:omundu/repositories/auth_repository.dart';
import 'package:omundu/services/storage_service.dart';

// ============================================
// FAKES
// ============================================

/// Fake storage for testing (in-memory).
class FakeFlutterSecureStorage extends Fake implements FlutterSecureStorage {
  final Map<String, String> _store = {};

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value != null) {
      _store[key] = value;
    } else {
      _store.remove(key);
    }
  }

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => _store[key];

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    _store.remove(key);
  }

  @override
  Future<void> deleteAll({
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    _store.clear();
  }
}

/// Fake ApiClient that returns configurable responses.
class FakeApiClient extends Fake implements ApiClient {
  Response? _nextResponse;
  ApiException? _nextError;
  String? lastPostPath;
  dynamic lastPostData;

  void setNextResponse(Response response) {
    _nextResponse = response;
    _nextError = null;
  }

  void setNextError(ApiException error) {
    _nextError = error;
    _nextResponse = null;
  }

  @override
  Future<Response<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    if (_nextError != null) throw _nextError!;
    lastPostPath = path;
    lastPostData = data;
    return _nextResponse! as Response<T>;
  }

  @override
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    if (_nextError != null) throw _nextError!;
    return _nextResponse! as Response<T>;
  }

  @override
  Future<Response<T>> patch<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    if (_nextError != null) throw _nextError!;
    return _nextResponse! as Response<T>;
  }
}

void main() {
  late AuthRepository authRepository;
  late FakeApiClient fakeApiClient;
  late StorageService storageService;

  setUp(() {
    fakeApiClient = FakeApiClient();
    storageService = StorageService(storage: FakeFlutterSecureStorage());
    authRepository = AuthRepository(
      apiClient: fakeApiClient,
      storageService: storageService,
    );
  });

  group('sendOtp', () {
    test('returns true on 200 response', () async {
      fakeApiClient.setNextResponse(
        Response(requestOptions: RequestOptions(), statusCode: 200),
      );

      final result = await authRepository.sendOtp('+237612345678');
      expect(result, isTrue);
    });

    test('returns true on 201 response', () async {
      fakeApiClient.setNextResponse(
        Response(requestOptions: RequestOptions(), statusCode: 201),
      );

      final result = await authRepository.sendOtp('+237612345678');
      expect(result, isTrue);
    });

    test('returns false on other status codes', () async {
      fakeApiClient.setNextResponse(
        Response(requestOptions: RequestOptions(), statusCode: 204),
      );

      final result = await authRepository.sendOtp('+237612345678');
      expect(result, isFalse);
    });

    test('rethrows ApiException', () async {
      fakeApiClient.setNextError(const NetworkException());

      expect(
        () => authRepository.sendOtp('+237612345678'),
        throwsA(isA<NetworkException>()),
      );
    });
  });

  group('verifyOtp', () {
    test('stores tokens and returns AuthResult on success', () async {
      fakeApiClient.setNextResponse(
        Response(
          requestOptions: RequestOptions(),
          statusCode: 200,
          data: {
            'access': 'access-token-abc',
            'refresh': 'refresh-token-xyz',
            'is_new_user': true,
          },
        ),
      );

      final result = await authRepository.verifyOtp(
        identifier: '+237612345678',
        otpCode: '123456',
        isEmail: false,
      );

      expect(result.isNewUser, isTrue);
      expect(result.user, isNull);

      // Verify tokens were stored
      expect(await storageService.getAccessToken(), 'access-token-abc');
      expect(await storageService.getRefreshToken(), 'refresh-token-xyz');
      expect(await storageService.getPhoneNumber(), '+237612345678');
    });

    test('parses user when present in response', () async {
      fakeApiClient.setNextResponse(
        Response(
          requestOptions: RequestOptions(),
          statusCode: 200,
          data: {
            'access': 'token-a',
            'refresh': 'token-r',
            'is_new_user': false,
            'user': {
              'id': 'user-1',
              'phone': '+237612345678',
              'displayName': 'Test User',
              'role': 'MENTOR',
              'createdAt': '2024-01-01T00:00:00.000',
              'updatedAt': '2024-01-01T00:00:00.000',
            },
          },
        ),
      );

      final result = await authRepository.verifyOtp(
        identifier: '+237612345678',
        otpCode: '123456',
        isEmail: false,
      );

      expect(result.isNewUser, isFalse);
      expect(result.user, isNotNull);
      expect(result.user!.id, 'user-1');
      expect(await storageService.getUserId(), 'user-1');
    });

    test('rethrows ApiException on error', () async {
      fakeApiClient.setNextError(
        const ValidationException(
          fieldErrors: {
            'otp': ['Invalid OTP code'],
          },
        ),
      );

      expect(
        () => authRepository.verifyOtp(
          identifier: '+237612345678',
          otpCode: '000000',
          isEmail: false,
        ),
        throwsA(isA<ValidationException>()),
      );
    });
  });

  group('completeProfile', () {
    test('returns UserModel on success', () async {
      fakeApiClient.setNextResponse(
        Response(
          requestOptions: RequestOptions(),
          statusCode: 200,
          data: {
            'id': 'user-1',
            'phone': '+237612345678',
            'displayName': 'Jane Doe',
            'role': 'MENTOR',
            'createdAt': '2024-01-01T00:00:00.000',
            'updatedAt': '2024-01-01T00:00:00.000',
          },
        ),
      );

      final user = await authRepository.completeProfile(
        displayName: 'Jane Doe',
        mentorSelectionMode: 'manual',
        countryCode: 'CM',
        city: 'Douala',
      );

      expect(user.id, 'user-1');
      expect(user.displayName, 'Jane Doe');
      expect(await storageService.getUserId(), 'user-1');
      expect(fakeApiClient.lastPostData, containsPair('country_code', 'CM'));
      expect(fakeApiClient.lastPostData, containsPair('city', 'Douala'));
    });

    test('sends sector chief country and city without mentor fields', () async {
      fakeApiClient.setNextResponse(
        Response(
          requestOptions: RequestOptions(),
          statusCode: 200,
          data: {
            'id': 'sector-chief-1',
            'phone': '+41791234567',
            'displayName': 'Sector Chief',
            'role': 'SECTOR_CHIEF',
            'country_code': 'CH',
            'city': 'Genève',
            'createdAt': '2024-01-01T00:00:00.000',
            'updatedAt': '2024-01-01T00:00:00.000',
          },
        ),
      );

      final user = await authRepository.completeProfile(
        displayName: 'Sector Chief',
        countryCode: 'ch',
        city: 'Genève',
      );

      expect(user.countryCode, 'CH');
      expect(user.city, 'Genève');
      expect(fakeApiClient.lastPostData, {
        'display_name': 'Sector Chief',
        'country_code': 'CH',
        'city': 'Genève',
      });
    });

    test('sends complementary email and phone', () async {
      fakeApiClient.setNextResponse(
        Response(
          requestOptions: RequestOptions(),
          statusCode: 200,
          data: {
            'id': 'user-2',
            'phone': '+237655000021',
            'email': 'amina@test.com',
            'displayName': 'Amina',
            'role': 'MENTEE',
            'createdAt': '2024-01-01T00:00:00.000',
            'updatedAt': '2024-01-01T00:00:00.000',
          },
        ),
      );

      await authRepository.completeProfile(
        displayName: 'Amina',
        countryCode: 'CM',
        city: 'Douala',
        email: 'Amina@test.com',
        phone: '+237655000021',
      );

      expect(
        fakeApiClient.lastPostData,
        containsPair('email', 'amina@test.com'),
      );
      expect(
        fakeApiClient.lastPostData,
        containsPair('phone', '+237655000021'),
      );
    });
  });

  group('uploadProfilePhoto', () {
    test(
      'uploads profile photo through backend relay and returns public URL',
      () async {
        fakeApiClient.setNextResponse(
          Response(
            requestOptions: RequestOptions(),
            statusCode: 200,
            data: {'public_url': 'https://assets.example.com/avatar.jpg'},
          ),
        );

        final publicUrl = await authRepository.uploadProfilePhoto(
          bytes: Uint8List.fromList(List<int>.filled(12, 1)),
          filename: 'avatar.jpg',
          mimeType: 'image/jpeg',
        );

        expect(publicUrl, 'https://assets.example.com/avatar.jpg');
        expect(fakeApiClient.lastPostPath, '/auth/profile/photo-upload/');
        expect(fakeApiClient.lastPostData, isA<FormData>());
      },
    );
  });

  group('getCurrentUser', () {
    test('returns user on success', () async {
      fakeApiClient.setNextResponse(
        Response(
          requestOptions: RequestOptions(),
          statusCode: 200,
          data: {
            'id': 'user-1',
            'phone': '+237612345678',
            'displayName': 'Jane',
            'role': 'MENTOR',
            'createdAt': '2024-01-01T00:00:00.000',
            'updatedAt': '2024-01-01T00:00:00.000',
          },
        ),
      );

      final user = await authRepository.getCurrentUser();
      expect(user, isNotNull);
      expect(user!.id, 'user-1');
    });

    test('returns null on UnauthorizedException', () async {
      fakeApiClient.setNextError(const UnauthorizedException());

      final user = await authRepository.getCurrentUser();
      expect(user, isNull);
    });
  });

  group('isAuthenticated', () {
    test('returns false when no tokens', () async {
      final result = await authRepository.isAuthenticated();
      expect(result, isFalse);
    });

    test('returns true when tokens exist', () async {
      await storageService.saveAccessToken('some-token');
      final result = await authRepository.isAuthenticated();
      expect(result, isTrue);
    });
  });

  group('logout', () {
    test('clears all stored data', () async {
      await storageService.saveAccessToken('token');
      await storageService.saveUserId('user-1');

      await authRepository.logout();

      expect(await storageService.getAccessToken(), isNull);
      expect(await storageService.getUserId(), isNull);
    });
  });

  group('getStoredUserId', () {
    test('returns stored user ID', () async {
      await storageService.saveUserId('user-42');
      final id = await authRepository.getStoredUserId();
      expect(id, 'user-42');
    });

    test('returns null when no user ID stored', () async {
      final id = await authRepository.getStoredUserId();
      expect(id, isNull);
    });
  });

  group('AuthResult', () {
    test('creates with required fields', () {
      const result = AuthResult(isNewUser: true);
      expect(result.isNewUser, isTrue);
      expect(result.user, isNull);
    });
  });
}
