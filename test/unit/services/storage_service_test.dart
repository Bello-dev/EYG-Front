import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/services/storage_service.dart';

/// A fake FlutterSecureStorage for testing.
///
/// Mimics the storage behavior using an in-memory Map.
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

void main() {
  late StorageService storageService;
  late FakeFlutterSecureStorage fakeStorage;

  setUp(() {
    fakeStorage = FakeFlutterSecureStorage();
    storageService = StorageService(storage: fakeStorage);
  });

  group('Access Token', () {
    test('saveAccessToken and getAccessToken round-trip', () async {
      await storageService.saveAccessToken('test-token-123');
      final result = await storageService.getAccessToken();
      expect(result, 'test-token-123');
    });

    test('getAccessToken returns null when not set', () async {
      final result = await storageService.getAccessToken();
      expect(result, isNull);
    });

    test('deleteAccessToken removes the token', () async {
      await storageService.saveAccessToken('test-token');
      await storageService.deleteAccessToken();
      final result = await storageService.getAccessToken();
      expect(result, isNull);
    });
  });

  group('Refresh Token', () {
    test('saveRefreshToken and getRefreshToken round-trip', () async {
      await storageService.saveRefreshToken('refresh-abc');
      final result = await storageService.getRefreshToken();
      expect(result, 'refresh-abc');
    });

    test('getRefreshToken returns null when not set', () async {
      final result = await storageService.getRefreshToken();
      expect(result, isNull);
    });

    test('deleteRefreshToken removes the token', () async {
      await storageService.saveRefreshToken('refresh-abc');
      await storageService.deleteRefreshToken();
      final result = await storageService.getRefreshToken();
      expect(result, isNull);
    });
  });

  group('Tokens (combined)', () {
    test('saveTokens stores both access and refresh tokens', () async {
      await storageService.saveTokens(
        accessToken: 'access-111',
        refreshToken: 'refresh-222',
      );
      expect(await storageService.getAccessToken(), 'access-111');
      expect(await storageService.getRefreshToken(), 'refresh-222');
    });

    test('deleteTokens removes both tokens', () async {
      await storageService.saveTokens(
        accessToken: 'access-111',
        refreshToken: 'refresh-222',
      );
      await storageService.deleteTokens();
      expect(await storageService.getAccessToken(), isNull);
      expect(await storageService.getRefreshToken(), isNull);
    });

    test('hasTokens returns true when access token exists', () async {
      await storageService.saveAccessToken('token');
      expect(await storageService.hasTokens(), isTrue);
    });

    test('hasTokens returns false when no access token', () async {
      expect(await storageService.hasTokens(), isFalse);
    });

    test('hasTokens returns false after deleteTokens', () async {
      await storageService.saveTokens(
        accessToken: 'access',
        refreshToken: 'refresh',
      );
      await storageService.deleteTokens();
      expect(await storageService.hasTokens(), isFalse);
    });
  });

  group('User Data', () {
    test('saveUserId and getUserId round-trip', () async {
      await storageService.saveUserId('user-abc-123');
      final result = await storageService.getUserId();
      expect(result, 'user-abc-123');
    });

    test('getUserId returns null when not set', () async {
      final result = await storageService.getUserId();
      expect(result, isNull);
    });

    test('savePhoneNumber and getPhoneNumber round-trip', () async {
      await storageService.savePhoneNumber('+237612345678');
      final result = await storageService.getPhoneNumber();
      expect(result, '+237612345678');
    });

    test('getPhoneNumber returns null when not set', () async {
      final result = await storageService.getPhoneNumber();
      expect(result, isNull);
    });
  });

  group('Onboarding', () {
    test('isOnboardingComplete returns false by default', () async {
      expect(await storageService.isOnboardingComplete(), isFalse);
    });

    test('setOnboardingComplete marks as complete', () async {
      await storageService.setOnboardingComplete();
      expect(await storageService.isOnboardingComplete(), isTrue);
    });
  });

  group('Persistent session', () {
    test(
      'isSessionValid stays true weeks after login if tokens exist',
      () async {
        await storageService.saveTokens(
          accessToken: 'access',
          refreshToken: 'refresh',
        );
        await storageService.startSession();
        await fakeStorage.write(
          key: 'session_created_at',
          value: DateTime.now()
              .subtract(const Duration(days: 60))
              .toIso8601String(),
        );

        expect(await storageService.isSessionValid(), isTrue);
        expect(await storageService.getAccessToken(), 'access');
        expect(await storageService.getRefreshToken(), 'refresh');
      },
    );

    test('isSessionValid is false only when tokens were cleared', () async {
      await storageService.saveTokens(
        accessToken: 'access',
        refreshToken: 'refresh',
      );
      await storageService.deleteTokens();

      expect(await storageService.isSessionValid(), isFalse);
    });
  });

  group('Clear All', () {
    test('clearAll removes all stored data', () async {
      await storageService.saveAccessToken('token');
      await storageService.saveRefreshToken('refresh');
      await storageService.saveUserId('user-id');
      await storageService.savePhoneNumber('+237612345678');
      await storageService.setOnboardingComplete();

      await storageService.clearAll();

      expect(await storageService.getAccessToken(), isNull);
      expect(await storageService.getRefreshToken(), isNull);
      expect(await storageService.getUserId(), isNull);
      expect(await storageService.getPhoneNumber(), isNull);
      expect(await storageService.isOnboardingComplete(), isFalse);
    });
  });
}
