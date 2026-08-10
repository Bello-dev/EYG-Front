import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/admin_biometric_gate.dart';
import '../../../core/auth/admin_passkey_service.dart';
import '../../../core/auth/admin_pin_pad.dart';
import '../../../core/auth/admin_pin_service.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';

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
    if (from != null && from.isNotEmpty && from.startsWith('/admin')) {
      return from;
    }
    return RoutePaths.adminDashboard;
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

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: () => context.go(RoutePaths.home),
                  icon: const Icon(Icons.arrow_back),
                ),
              ),
              const Spacer(),
              Icon(
                kIsWeb ? Icons.key : Icons.fingerprint,
                size: 72,
                color: AppColors.primary.withValues(alpha: 0.9),
              ),
              const SizedBox(height: 24),
              Text(
                !kIsWeb && !_biometricEnabled
                    ? tr('admin.biometric_activate_title')
                    : tr('admin.unlock_title'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.error),
                ),
              ],
              const Spacer(),
              if (_loading || _busy)
                const Center(child: CircularProgressIndicator())
              else ...[
                if (!kIsWeb && _deviceAuthAvailable)
                  FilledButton.icon(
                    onPressed: _biometricEnabled
                        ? _tryAuthenticate
                        : _activateBiometric,
                    icon: const Icon(Icons.fingerprint),
                    label: Text(
                      tr(
                        _biometricEnabled
                            ? 'admin.unlock_cta'
                            : 'admin.biometric_activate_cta',
                      ),
                    ),
                  ),
                if (kIsWeb) ...[
                  if (!_passkeySupported)
                    Text(
                      tr('admin.unlock_passkey_unsupported'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.error),
                    )
                  else if (_statusLoadFailed)
                    FilledButton.icon(
                      onPressed: _retryStatus,
                      icon: const Icon(Icons.refresh),
                      label: Text(tr('admin.unlock_passkey_retry')),
                    )
                  else if (_hasPasskey) ...[
                    FilledButton.icon(
                      onPressed: _unlockWithPasskey,
                      icon: const Icon(Icons.key),
                      label: Text(tr('admin.unlock_passkey_cta')),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: _recoverPasskeysWithPin,
                      child: Text(tr('admin.unlock_passkey_recover')),
                    ),
                  ] else
                    FilledButton.icon(
                      onPressed: _registerPasskey,
                      icon: const Icon(Icons.vpn_key),
                      label: Text(tr('admin.unlock_passkey_register')),
                    ),
                ],
                if (showNativeFallback) ...[
                  if (_deviceAuthAvailable) const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: _continueWithoutDeviceAuth,
                    child: Text(tr('admin.unlock_continue')),
                  ),
                ],
              ],
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
