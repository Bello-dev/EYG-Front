import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:omundu/core/di/service_locator.dart';
import 'package:omundu/features/auth/model/user_model.dart';
import 'package:omundu/repositories/auth_repository.dart';
import 'package:omundu/services/media_cache_service.dart';
import 'package:omundu/services/storage_service.dart';

class RecordingAuthRepository extends Fake implements AuthRepository {
  RecordingAuthRepository(this.calls);

  final List<String> calls;

  @override
  Future<UserModel?> getCachedCurrentUser() async => null;

  @override
  Future<void> logout() async {
    calls.add('clear-auth');
  }
}

class StubStorageService extends Fake implements StorageService {
  @override
  Future<bool> isOnboardingComplete() async => true;
}

class HangingOnboardingStorage extends Fake implements StorageService {
  @override
  Future<bool> isOnboardingComplete() => Completer<bool>().future;
}

class RecordingMediaCacheService extends Fake implements MediaCacheService {
  RecordingMediaCacheService(this.calls);

  final List<String> calls;

  @override
  Future<void> clearAllCachedMedia() async {
    calls.add('clear-media');
  }
}

class PersistentAuthRepository extends Fake implements AuthRepository {
  var logoutCalled = false;

  @override
  Future<bool> isAuthenticated() async => true;

  @override
  Future<bool> isSessionValid() async => false;

  @override
  Future<void> logout() async {
    logoutCalled = true;
  }

  @override
  Future<UserModel?> getCachedCurrentUser() async => UserModel(
    id: 'user-1',
    phone: '+237600000000',
    displayName: 'Daniel',
    role: UserRole.superAdmin,
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
    profileComplete: true,
  );
}

class HangingCurrentUserRepository extends PersistentAuthRepository {
  @override
  Future<UserModel?> getCachedCurrentUser() async => null;

  @override
  Future<UserModel?> getCurrentUser() => Completer<UserModel?>().future;
}

void main() {
  test('explicit logout unregisters push before clearing auth', () async {
    final calls = <String>[];
    final notifier = AuthStateNotifier(
      authRepository: RecordingAuthRepository(calls),
      storageService: StubStorageService(),
      mediaCacheService: RecordingMediaCacheService(calls),
    );
    addTearDown(notifier.dispose);
    notifier.setBeforeExplicitLogout(() async {
      calls.add('unregister-device');
    });

    await notifier.logout();

    expect(calls, ['unregister-device', 'clear-media', 'clear-auth']);
    expect(notifier.state, AppAuthState.unauthenticated);
  });

  test('logout still clears auth when device cleanup fails', () async {
    final calls = <String>[];
    final notifier = AuthStateNotifier(
      authRepository: RecordingAuthRepository(calls),
      storageService: StubStorageService(),
      mediaCacheService: RecordingMediaCacheService(calls),
    );
    addTearDown(notifier.dispose);
    notifier.setBeforeExplicitLogout(() async {
      throw StateError('offline');
    });

    await notifier.logout();

    expect(calls, ['clear-media', 'clear-auth']);
    expect(notifier.state, AppAuthState.unauthenticated);
  });

  test(
    'startup restores persisted login without a local session timer',
    () async {
      final repo = PersistentAuthRepository();
      final notifier = AuthStateNotifier(
        authRepository: repo,
        storageService: StubStorageService(),
        mediaCacheService: RecordingMediaCacheService(<String>[]),
      );
      addTearDown(notifier.dispose);

      await notifier.initialize();

      expect(repo.logoutCalled, isFalse);
      expect(notifier.state, AppAuthState.authenticated);
    },
  );

  test('startup exits loading when secure onboarding storage hangs', () async {
    final notifier = AuthStateNotifier(
      authRepository: RecordingAuthRepository(<String>[]),
      storageService: HangingOnboardingStorage(),
      mediaCacheService: RecordingMediaCacheService(<String>[]),
      startupOperationTimeout: const Duration(milliseconds: 10),
    );
    addTearDown(notifier.dispose);

    await notifier.initialize();

    expect(notifier.state, AppAuthState.unauthenticated);
  });

  test(
    'startup falls back instead of waiting forever for the API user',
    () async {
      final notifier = AuthStateNotifier(
        authRepository: HangingCurrentUserRepository(),
        storageService: StubStorageService(),
        mediaCacheService: RecordingMediaCacheService(<String>[]),
        startupOperationTimeout: const Duration(milliseconds: 10),
      );
      addTearDown(notifier.dispose);

      await notifier.initialize();

      expect(notifier.state, AppAuthState.unauthenticated);
    },
  );
}
