import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/admin_biometric_gate.dart';
import '../../../core/auth/admin_pin_service.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';

/// Device biometric / credentials unlock before admin HQ workspace.
class AdminUnlockView extends ConsumerStatefulWidget {
  const AdminUnlockView({super.key, this.redirectTo});

  final String? redirectTo;

  @override
  ConsumerState<AdminUnlockView> createState() => _AdminUnlockViewState();
}

class _AdminUnlockViewState extends ConsumerState<AdminUnlockView>
    with WidgetsBindingObserver {
  bool _busy = false;
  String? _error;
  bool _deviceAuthAvailable = false;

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
    if (!mounted) return;
    setState(() => _deviceAuthAvailable = available);

    if (gate.isUnlocked) {
      await _afterDeviceUnlock();
      return;
    }
    if (available) {
      await _tryAuthenticate();
    }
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

  /// Fallback when biometrics/device credentials are unavailable (e.g. web/desktop).
  Future<void> _continueWithoutDeviceAuth() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final gate = ref.read(adminBiometricGateProvider);
    await gate.markUnlocked();
    await _afterDeviceUnlock();
  }

  Future<void> _afterDeviceUnlock() async {
    final gate = ref.read(adminBiometricGateProvider);
    final pinService = ref.read(adminPinServiceProvider);
    try {
      final status = await pinService.getStatus();
      gate.setPinSet(status.pinSet);
      if (!mounted) return;
      final dest = _destination();
      if (!status.pinSet) {
        context.go(
          '${RoutePaths.adminPinSetup}?from=${Uri.encodeComponent(dest)}',
        );
        return;
      }
      context.go(dest);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = tr('admin.unlock_pin_status_failed');
      });
    }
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
    final showFallback = !_deviceAuthAvailable || kIsWeb;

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
                Icons.fingerprint,
                size: 72,
                color: AppColors.primary.withValues(alpha: 0.9),
              ),
              const SizedBox(height: 24),
              Text(
                tr('admin.unlock_title'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                tr('admin.unlock_subtitle'),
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
              if (_busy)
                const Center(child: CircularProgressIndicator())
              else ...[
                if (_deviceAuthAvailable)
                  FilledButton.icon(
                    onPressed: _tryAuthenticate,
                    icon: const Icon(Icons.fingerprint),
                    label: Text(tr('admin.unlock_cta')),
                  ),
                if (showFallback) ...[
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
