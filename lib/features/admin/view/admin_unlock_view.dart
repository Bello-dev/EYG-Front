import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/admin_biometric_gate.dart';
import '../../../core/auth/admin_passkey_service.dart';
import '../../../core/auth/admin_pin_pad.dart';
import '../../../core/auth/admin_pin_service.dart';
import '../../../core/neo/neo.dart';
import '../../../core/router/app_router.dart';

/// Device biometric / passkey unlock before admin HQ workspace.
class AdminUnlockView extends ConsumerStatefulWidget {
  const AdminUnlockView({super.key, this.redirectTo});

  final String? redirectTo;

  @override
  ConsumerState<AdminUnlockView> createState() => _AdminUnlockViewState();
}

class _AdminUnlockViewState extends ConsumerState<AdminUnlockView>
    with WidgetsBindingObserver {
  bool _busy = false;
  bool _loading = true;
  String? _error;
  bool _deviceAuthAvailable = false;
  bool _biometricEnabled = false;
  bool _passkeySupported = false;
  bool _hasPasskey = false;
  bool _statusLoadFailed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final gate = ref.read(adminBiometricGateProvider);
      if (!gate.isUnlocked && mounted) {
        setState(() {});
      }
    }
  }

  Future<void> _bootstrap() async {
    final gate = ref.read(adminBiometricGateProvider);
    final available = await gate.canUseDeviceAuth();
    var passkeySupported = false;
    var hasPasskey = false;
    var statusLoadFailed = false;

    if (kIsWeb) {
      final passkeys = ref.read(adminPasskeyServiceProvider);
      passkeySupported = passkeys.isPlatformSupported;
      if (passkeySupported) {
        try {
          final status = await passkeys.getStatus();
          hasPasskey = status.hasPasskey;
        } catch (_) {
          statusLoadFailed = true;
          if (!mounted) return;
          setState(() {
            _loading = false;
            _deviceAuthAvailable = available;
            _passkeySupported = passkeySupported;
            _hasPasskey = false;
            _statusLoadFailed = true;
            _error = tr('admin.unlock_passkey_status_failed');
          });
          return;
        }
      }
    }

    if (!mounted) return;
    setState(() {
      _deviceAuthAvailable = available;
      _biometricEnabled = gate.biometricEnabled;
      _passkeySupported = passkeySupported;
      _hasPasskey = hasPasskey;
      _statusLoadFailed = statusLoadFailed;
      _loading = false;
    });

    if (gate.isUnlocked) {
      await _afterDeviceUnlock();
      return;
    }
    if (!kIsWeb && available) {
      // Start the native prompt automatically, while keeping the button
      // available for cancellation, retry, or first-time activation.
      if (gate.biometricEnabled) {
        await _tryAuthenticate();
      } else {
        await _activateBiometric();
      }
    }
  }

  Future<void> _activateBiometric() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final gate = ref.read(adminBiometricGateProvider);
    final ok = await gate.authenticate(
      reason: tr('admin.biometric_activate_reason'),
    );
    if (!mounted) return;
    if (!ok) {
      setState(() {
        _busy = false;
        _error = tr('admin.biometric_activate_failed');
      });
      return;
    }
    await gate.enableBiometric();
    await gate.markUnlocked();
    if (!mounted) return;
    setState(() => _biometricEnabled = true);
    await _afterDeviceUnlock();
  }

  Future<void> _retryStatus() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _loading = true;
      _error = null;
      _statusLoadFailed = false;
    });
    await _bootstrap();
    if (!mounted) return;
    setState(() => _busy = false);
  }

  Future<void> _tryAuthenticate() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final gate = ref.read(adminBiometricGateProvider);
    final ok = await gate.authenticate(reason: tr('admin.unlock_reason'));
    if (!mounted) return;
    if (!ok) {
      setState(() {
        _busy = false;
        _error = tr('admin.unlock_failed');
      });
      return;
    }
    await gate.markUnlocked();
    await _afterDeviceUnlock();
  }

  Future<void> _registerPasskey() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final pinService = ref.read(adminPinServiceProvider);
      final pinStatus = await pinService.getStatus();
      String? stepUp;
      if (pinStatus.pinSet) {
        if (!mounted) return;
        stepUp = await ensureAdminStepUp(
          context,
          pinService,
          title: tr('admin.pin_verify_title'),
          subtitle: tr('admin.unlock_passkey_register_pin_subtitle'),
        );
        if (stepUp == null) {
          if (!mounted) return;
          setState(() => _busy = false);
          return;
        }
      }
      final status = await ref
          .read(adminPasskeyServiceProvider)
          .register(name: 'Web', stepUpToken: stepUp);
      if (!mounted) return;
      setState(() => _hasPasskey = status.hasPasskey);
      final gate = ref.read(adminBiometricGateProvider);
      await gate.markUnlocked();
      await _afterDeviceUnlock();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = tr('admin.unlock_passkey_failed');
      });
    }
  }

  Future<void> _unlockWithPasskey() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(adminPasskeyServiceProvider).authenticate();
      if (!mounted) return;
      final gate = ref.read(adminBiometricGateProvider);
      await gate.markUnlocked();
      await _afterDeviceUnlock();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = tr('admin.unlock_passkey_failed');
      });
    }
  }

  /// PIN-gated recovery when the authenticator is lost.
  Future<void> _recoverPasskeysWithPin() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final pinService = ref.read(adminPinServiceProvider);
      final stepUp = await ensureAdminStepUp(
        context,
        pinService,
        title: tr('admin.pin_verify_title'),
        subtitle: tr('admin.unlock_passkey_recover_subtitle'),
      );
      if (stepUp == null) {
        if (!mounted) return;
        setState(() => _busy = false);
        return;
      }
      final status = await ref
          .read(adminPasskeyServiceProvider)
          .revokeAll(stepUpToken: stepUp);
      if (!mounted) return;
      setState(() {
        _hasPasskey = status.hasPasskey;
        _busy = false;
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = tr('admin.unlock_passkey_recover_failed');
      });
    }
  }

  /// Fallback when biometrics are unavailable on native (not used on web).
  Future<void> _continueWithoutDeviceAuth() async {
    if (_busy || kIsWeb) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final gate = ref.read(adminBiometricGateProvider);
    await gate.markUnlocked();
    await _afterDeviceUnlock();
  }

  Future<void> _afterDeviceUnlock() async {
    final dest = _destination();
    if (!mounted) return;
    // Entering the workspace is local and offline-capable. Sensitive
    // actions perform their own PIN step-up check when needed.
    context.go(dest);
  }

  String _destination() {
    final from = widget.redirectTo;
    if (from != null &&
        from.isNotEmpty &&
        (from.startsWith('/admin') || from.startsWith('/hq'))) {
      return from;
    }
    return RoutePaths.home;
  }

  @override
  Widget build(BuildContext context) {
    final showNativeFallback = !kIsWeb && !_deviceAuthAvailable;
    final subtitle = kIsWeb
        ? tr('admin.unlock_subtitle_web')
        : _biometricEnabled
        ? tr('admin.unlock_subtitle')
        : _deviceAuthAvailable
        ? tr('admin.biometric_activate_subtitle')
        : tr('admin.biometric_unavailable');

    Widget primary(String label, IconData icon, VoidCallback onTap) =>
        LedgeButton(
          expand: true,
          icon: icon,
          label: label,
          color: NeoColors.primary,
          ledge: NeoColors.ledgeBlue,
          onPressed: onTap,
        );
    Widget secondary(String label, VoidCallback onTap) =>
        NeoChip(label: label, wide: true, onTap: onTap);

    return NeoPageScaffold(
      eyebrow: 'Espace HQ',
      title: !kIsWeb && !_biometricEnabled
          ? tr('admin.biometric_activate_title')
          : tr('admin.unlock_title'),
      showNav: false,
      onBack: () => context.go(RoutePaths.home),
      children: [
        NeoCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: NeoColors.blueSoft,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: NeoColors.blueEdge, width: 2),
                    boxShadow: const [
                      BoxShadow(
                        color: NeoColors.blueEdge,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(
                    kIsWeb ? Icons.key : Icons.fingerprint,
                    size: 46,
                    color: NeoColors.primary,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: NeoText.muted.copyWith(fontSize: 12.5),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                NeoStatusPill(label: _error!, tone: NeoTone.danger),
              ],
              const SizedBox(height: 20),
              if (_loading || _busy)
                const NeoLoadingState()
              else ...[
                if (!kIsWeb && _deviceAuthAvailable)
                  primary(
                    tr(
                      _biometricEnabled
                          ? 'admin.unlock_cta'
                          : 'admin.biometric_activate_cta',
                    ),
                    Icons.fingerprint,
                    _biometricEnabled ? _tryAuthenticate : _activateBiometric,
                  ),
                if (kIsWeb) ...[
                  if (!_passkeySupported)
                    NeoStatusPill(
                      label: tr('admin.unlock_passkey_unsupported'),
                      tone: NeoTone.danger,
                    )
                  else if (_statusLoadFailed)
                    primary(
                      tr('admin.unlock_passkey_retry'),
                      Icons.refresh,
                      _retryStatus,
                    )
                  else if (_hasPasskey) ...[
                    primary(
                      tr('admin.unlock_passkey_cta'),
                      Icons.key,
                      _unlockWithPasskey,
                    ),
                    const SizedBox(height: 10),
                    secondary(
                      tr('admin.unlock_passkey_recover'),
                      _recoverPasskeysWithPin,
                    ),
                  ] else
                    primary(
                      tr('admin.unlock_passkey_register'),
                      Icons.vpn_key,
                      _registerPasskey,
                    ),
                ],
                if (showNativeFallback) ...[
                  if (_deviceAuthAvailable) const SizedBox(height: 10),
                  secondary(
                    tr('admin.unlock_continue'),
                    _continueWithoutDeviceAuth,
                  ),
                ],
              ],
            ],
          ),
        ),
      ],
    );
  }
}
