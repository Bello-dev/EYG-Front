import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/admin_biometric_gate.dart';
import '../../../core/auth/admin_pin_pad.dart';
import '../../../core/auth/admin_pin_service.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';

/// Mandatory first-time (or rotate) admin app PIN setup.
class AdminPinSetupView extends ConsumerStatefulWidget {
  const AdminPinSetupView({super.key, this.redirectTo});

  final String? redirectTo;

  @override
  ConsumerState<AdminPinSetupView> createState() => _AdminPinSetupViewState();
}

class _AdminPinSetupViewState extends ConsumerState<AdminPinSetupView> {
  bool _loading = true;
  bool _pinSet = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final status = await ref.read(adminPinServiceProvider).getStatus();
      if (!mounted) return;
      _pinSet = status.pinSet;
      ref.read(adminBiometricGateProvider).setPinSet(status.pinSet);
    } catch (_) {
      if (!mounted) return;
      _error = tr('admin.unlock_pin_status_failed');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          title: Text(tr('admin.pin_setup_appbar')),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_error!, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _loadStatus,
                  child: Text(tr('common.retry')),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text(tr('admin.pin_setup_appbar')),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go(RoutePaths.home),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: AdminPinSetupForm(
            requireCurrentPin: _pinSet,
            onSubmit: (pin, {currentPin}) async {
              final service = ref.read(adminPinServiceProvider);
              await service.setupPin(pin: pin, currentPin: currentPin);
              ref.read(adminBiometricGateProvider).setPinSet(true);
              if (!context.mounted) return;
              final dest =
                  (widget.redirectTo != null &&
                      widget.redirectTo!.isNotEmpty &&
                      widget.redirectTo!.startsWith('/admin'))
                  ? widget.redirectTo!
                  : RoutePaths.adminDashboard;
              context.go(dest);
            },
          ),
        ),
      ),
    );
  }
}
