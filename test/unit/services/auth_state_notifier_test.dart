import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/core/di/service_locator.dart';
import 'package:mentor_her/features/auth/model/user_model.dart';
import 'package:mentor_her/repositories/auth_repository.dart';
import 'package:mentor_her/services/storage_service.dart';

class RecordingAuthRepository extends Fake implements AuthRepository {
  RecordingAuthRepository(this.calls);

  final List<String> calls;

  @override
  Future<void> logout() async {
    calls.add('clear-auth');
  }
}

class StubStorageService extends Fake implements StorageService {
  @override
  Future<bool> isOnboardingComplete() async => true;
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

void main() {
  test('explicit logout unregisters push before clearing auth', () async {
    final calls = <String>[];
    final notifier = AuthStateNotifier(
      authRepository: RecordingAuthRepository(calls),
      storageService: StubStorageService(),
    );
    addTearDown(notifier.dispose);
    notifier.setBeforeExplicitLogout(() async {
      calls.add('unregister-device');
    });

    await notifier.logout();

    expect(calls, ['unregister-device', 'clear-auth']);
    expect(notifier.state, AppAuthState.unauthenticated);
  });

  test('logout still clears auth when device cleanup fails', () async {
    final calls = <String>[];
    final notifier = AuthStateNotifier(
      authRepository: RecordingAuthRepository(calls),
      storageService: StubStorageService(),
    );
    addTearDown(notifier.dispose);
    notifier.setBeforeExplicitLogout(() async {
      throw StateError('offline');
    });

    await notifier.logout();

    expect(calls, ['clear-auth']);
    expect(notifier.state, AppAuthState.unauthenticated);
  });

  test(
    'startup restores persisted login without a local session timer',
    () async {
      final repo = PersistentAuthRepository();
      final notifier = AuthStateNotifier(
        authRepository: repo,
        storageService: StubStorageService(),
      );
      addTearDown(notifier.dispose);

      await notifier.initialize();

      expect(repo.logoutCalled, isFalse);
      expect(notifier.state, AppAuthState.authenticated);
    },
  );
}
