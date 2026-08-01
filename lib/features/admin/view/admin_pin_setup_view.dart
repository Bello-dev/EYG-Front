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
class AdminPinSetupView extends ConsumerWidget {
  const AdminPinSetupView({super.key, this.redirectTo});

  final String? redirectTo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gate = ref.watch(adminBiometricGateProvider);
    final requireCurrent = gate.pinSet == true;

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
            requireCurrentPin: requireCurrent,
            onSubmit: (pin, {currentPin}) async {
              final service = ref.read(adminPinServiceProvider);
              await service.setupPin(pin: pin, currentPin: currentPin);
              ref.read(adminBiometricGateProvider).setPinSet(true);
              if (!context.mounted) return;
              final dest =
                  (redirectTo != null &&
                      redirectTo!.isNotEmpty &&
                      redirectTo!.startsWith('/admin'))
                  ? redirectTo!
                  : RoutePaths.adminDashboard;
              context.go(dest);
            },
          ),
        ),
      ),
    );
  }
}
