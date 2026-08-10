import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

import '../../services/storage_service.dart';
import '../di/service_locator.dart';
import 'admin_pin_service.dart';

/// Client-side admin unlock TTL (device biometric / device credentials).
const Duration kAdminBiometricTtl = Duration(minutes: 10);

/// Tracks whether the admin workspace is unlocked on this device.
class AdminBiometricGate extends ChangeNotifier {
  AdminBiometricGate({
    required StorageService storageService,
    LocalAuthentication? localAuth,
  }) : _storage = storageService,
       _localAuth = localAuth ?? LocalAuthentication();

  final StorageService _storage;
  final LocalAuthentication _localAuth;

  DateTime? _unlockedAt;
  bool? _pinSet;
  bool _biometricEnabled = false;
  bool _hydrated = false;

  bool get isHydrated => _hydrated;

  /// True only after the admin explicitly enrolled this device in MentorHer.
  bool get biometricEnabled => _biometricEnabled;

  /// `null` until status is known; `false` forces PIN setup.
  bool? get pinSet => _pinSet;

  bool get isUnlocked {
    final at = _unlockedAt;
    if (at == null) return false;
    return DateTime.now().difference(at) < kAdminBiometricTtl;
  }

  /// Load unlock timestamp from secure storage (call once at startup).
  Future<void> hydrate() async {
    final values = await Future.wait([
      _storage.getAdminUnlockedAt(),
      _storage.isAdminBiometricEnabled(),
    ]);
    _unlockedAt = values[0] as DateTime?;
    _biometricEnabled = values[1] as bool;
    if (_unlockedAt != null && !isUnlocked) {
      _unlockedAt = null;
      await _storage.clearAdminUnlockedAt();
    }
    _hydrated = true;
    notifyListeners();
  }

  void setPinSet(bool value) {
    if (_pinSet == value) return;
    _pinSet = value;
    notifyListeners();
  }

  Future<bool> canUseDeviceAuth() async {
    if (kIsWeb) return false;
    try {
      if (!await _localAuth.isDeviceSupported() ||
          !await _localAuth.canCheckBiometrics) {
        return false;
      }
      final available = await _localAuth.getAvailableBiometrics();
      return available.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Prompt biometrics or device PIN/pattern. Returns false if cancelled/failed.
  Future<bool> authenticate({
    String reason = 'Unlock the admin workspace',
  }) async {
    if (kIsWeb) {
      return false;
    }
    try {
      final supported = await _localAuth.isDeviceSupported();
      if (!supported) return false;
      final ok = await _localAuth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );
      return ok;
    } catch (_) {
      return false;
    }
  }

  /// Persist the user's explicit biometric opt-in for future admin unlocks.
  Future<void> enableBiometric() async {
    _biometricEnabled = true;
    await _storage.setAdminBiometricEnabled(true);
    notifyListeners();
  }

  Future<void> disableBiometric() async {
    _biometricEnabled = false;
    _unlockedAt = null;
    await Future.wait([
      _storage.setAdminBiometricEnabled(false),
      _storage.clearAdminUnlockedAt(),
    ]);
    notifyListeners();
  }

  Future<void> markUnlocked() async {
    final now = DateTime.now();
    _unlockedAt = now;
    await _storage.saveAdminUnlockedAt(now);
    notifyListeners();
  }

  Future<void> lock() async {
    _unlockedAt = null;
    _pinSet = null;
    await _storage.clearAdminUnlockedAt();
    notifyListeners();
  }
}

final adminBiometricGateProvider = ChangeNotifierProvider<AdminBiometricGate>((
  ref,
) {
  final gate = AdminBiometricGate(
    storageService: ref.watch(storageServiceProvider),
  );
  // Fire-and-forget hydrate; redirect waits for isHydrated via notify.
  unawaited(gate.hydrate());
  ref
    ..listen<AppAuthState>(authStateProvider, (previous, next) {
      if (next == AppAuthState.unauthenticated ||
          next == AppAuthState.banned ||
          next == AppAuthState.needsOnboarding) {
        unawaited(gate.lock());
        ref.read(adminPinServiceProvider).clearStepUp();
      }
    })
    ..onDispose(gate.dispose);
  return gate;
});
