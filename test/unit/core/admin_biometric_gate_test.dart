import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/core/auth/admin_biometric_gate.dart';
import 'package:mentor_her/services/storage_service.dart';

class _FakeStorage extends Fake implements FlutterSecureStorage {
  final Map<String, String> store = {};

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
    if (value == null) {
      store.remove(key);
    } else {
      store[key] = value;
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
  }) async => store[key];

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
    store.remove(key);
  }
}

void main() {
  test('markUnlocked persists and isUnlocked respects TTL', () async {
    final storage = StorageService(storage: _FakeStorage());
    final gate = AdminBiometricGate(storageService: storage);

    expect(gate.isUnlocked, isFalse);
    await gate.markUnlocked();
    expect(gate.isUnlocked, isTrue);

    final saved = await storage.getAdminUnlockedAt();
    expect(saved, isNotNull);

    await gate.lock();
    expect(gate.isUnlocked, isFalse);
    expect(await storage.getAdminUnlockedAt(), isNull);
  });

  test('hydrate restores recent unlock', () async {
    final fake = _FakeStorage();
    final storage = StorageService(storage: fake);
    await storage.saveAdminUnlockedAt(DateTime.now());

    final gate = AdminBiometricGate(storageService: storage);
    await gate.hydrate();
    expect(gate.isUnlocked, isTrue);
    expect(gate.isHydrated, isTrue);
  });

  test('hydrate clears expired unlock', () async {
    final storage = StorageService(storage: _FakeStorage());
    await storage.saveAdminUnlockedAt(
      DateTime.now().subtract(const Duration(minutes: 20)),
    );

    final gate = AdminBiometricGate(storageService: storage);
    await gate.hydrate();
    expect(gate.isUnlocked, isFalse);
  });

  test('biometric enrollment is disabled by default', () async {
    final storage = StorageService(storage: _FakeStorage());
    final gate = AdminBiometricGate(storageService: storage);

    await gate.hydrate();

    expect(gate.biometricEnabled, isFalse);
    expect(await storage.isAdminBiometricEnabled(), isFalse);
  });

  test('biometric enrollment persists and survives workspace lock', () async {
    final fake = _FakeStorage();
    final storage = StorageService(storage: fake);
    final gate = AdminBiometricGate(storageService: storage);

    await gate.enableBiometric();
    await gate.markUnlocked();
    await gate.lock();

    expect(gate.biometricEnabled, isTrue);
    expect(gate.isUnlocked, isFalse);

    final restored = AdminBiometricGate(storageService: storage);
    await restored.hydrate();
    expect(restored.biometricEnabled, isTrue);
  });

  test('disabling biometrics clears enrollment and active unlock', () async {
    final storage = StorageService(storage: _FakeStorage());
    final gate = AdminBiometricGate(storageService: storage);

    await gate.enableBiometric();
    await gate.markUnlocked();
    await gate.disableBiometric();

    expect(gate.biometricEnabled, isFalse);
    expect(gate.isUnlocked, isFalse);
    expect(await storage.isAdminBiometricEnabled(), isFalse);
  });
}
