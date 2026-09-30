import 'package:easy_localization/easy_localization.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_colors.dart';
import 'admin_pin_service.dart';

/// Shows a 4-digit PIN pad and returns the entered PIN, or null if cancelled.
Future<String?> showAdminPinDialog(
  BuildContext context, {
  String? title,
  String? subtitle,
}) => showModalBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  elevation: 0,
  backgroundColor: AppColors.background,
  shape: const RoundedRectangleBorder(),
  builder: (ctx) => AdminPinPadSheet(
    title: title ?? tr('admin.pin_verify_title'),
    subtitle: subtitle ?? tr('admin.pin_verify_subtitle'),
  ),
);

/// Ensures a valid step-up token exists (cached or via PIN dialog).
/// Returns null if the user cancels.
Future<String?> ensureAdminStepUp(
  BuildContext context,
  AdminPinService pinService, {
  String? title,
  String? subtitle,
}) async {
  final cached = pinService.cachedStepUpToken;
  if (cached != null) return cached;

  // Check only when a sensitive action is requested. This keeps entering the
  // admin workspace offline-capable without leaving first-time setup hidden.
  try {
    final status = await pinService.getStatus();
    if (!status.pinSet) {
      final from = Uri.encodeComponent(GoRouterState.of(context).uri.toString());
      if (context.mounted) {
        context.go('/admin/pin-setup?from=$from');
      }
      return null;
    }
  } on DioException {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('common.network_error')),
          backgroundColor: AppColors.error,
        ),
      );
    }
    return null;
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('admin.unlock_pin_status_failed')),
          backgroundColor: AppColors.error,
        ),
      );
    }
    return null;
  }

  final pin = await showAdminPinDialog(
    context,
    title: title,
    subtitle: subtitle,
  );
  if (pin == null || !context.mounted) return null;

  try {
    return await pinService.verifyPin(pin);
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('admin.pin_verify_failed')),
          backgroundColor: AppColors.error,
        ),
      );
    }
    return null;
  }
}

class AdminPinPadSheet extends StatefulWidget {
  const AdminPinPadSheet({
    required this.title,
    required this.subtitle,
    this.confirmLabel,
    super.key,
  });

  final String title;
  final String subtitle;
  final String? confirmLabel;

  @override
  State<AdminPinPadSheet> createState() => _AdminPinPadSheetState();
}

class _AdminPinPadSheetState extends State<AdminPinPadSheet> {
  String _pin = '';

  void _append(String digit) {
    if (_pin.length >= 4) return;
    HapticFeedback.selectionClick();
    setState(() => _pin += digit);
    if (_pin.length == 4) {
      Navigator.of(context).pop(_pin);
    }
  }

  void _backspace() {
    if (_pin.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final compact = media.size.height < 700;
    final bottomInset = media.viewInsets.bottom;
    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(24, compact ? 12 : 20, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.textSecondary.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              SizedBox(height: compact ? 12 : 20),
              Text(
                widget.title,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.subtitle,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              SizedBox(height: compact ? 16 : 28),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(4, (i) {
                  final filled = i < _pin.length;
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: filled
                          ? AppColors.primary
                          : AppColors.textSecondary.withValues(alpha: 0.25),
                    ),
                  );
                }),
              ),
              SizedBox(height: compact ? 16 : 28),
              _PinKeypad(onDigit: _append, onBackspace: _backspace),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(tr('common.cancel')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PinKeypad extends StatelessWidget {
  const _PinKeypad({required this.onDigit, required this.onBackspace});

  final void Function(String digit) onDigit;
  final VoidCallback onBackspace;

  @override
  Widget build(BuildContext context) {
    Widget key(String label, {VoidCallback? onTap, IconData? icon}) => SizedBox(
      width: 72,
      height: 56,
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Center(
            child: icon != null
                ? Icon(icon, color: AppColors.textPrimary)
                : Text(
                    label,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
          ),
        ),
      ),
    );

    return Column(
      children: [
        for (final row in [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: row
                  .map((d) => key(d, onTap: () => onDigit(d)))
                  .toList(),
            ),
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            const SizedBox(width: 72, height: 56),
            key('0', onTap: () => onDigit('0')),
            key('', icon: Icons.backspace_outlined, onTap: onBackspace),
          ],
        ),
      ],
    );
  }
}

/// Full-screen dual-entry PIN setup/confirm widget body.
class AdminPinSetupForm extends StatefulWidget {
  const AdminPinSetupForm({
    required this.onSubmit,
    this.requireCurrentPin = false,
    super.key,
  });

  final Future<void> Function(String pin, {String? currentPin}) onSubmit;
  final bool requireCurrentPin;

  @override
  State<AdminPinSetupForm> createState() => _AdminPinSetupFormState();
}

class _AdminPinSetupFormState extends State<AdminPinSetupForm> {
  String _current = '';
  String _first = '';
  String _confirm = '';
  String? _error;
  bool _busy = false;
  int _step = 0; // 0 current (optional), 1 new, 2 confirm

  @override
  void initState() {
    super.initState();
    _step = widget.requireCurrentPin ? 0 : 1;
  }

  String get _activeValue {
    switch (_step) {
      case 0:
        return _current;
      case 1:
        return _first;
      default:
        return _confirm;
    }
  }

  set _activeValue(String value) {
    switch (_step) {
      case 0:
        _current = value;
      case 1:
        _first = value;
      default:
        _confirm = value;
    }
  }

  String get _stepTitle {
    switch (_step) {
      case 0:
        return tr('admin.pin_current_title');
      case 1:
        return tr('admin.pin_setup_title');
      default:
        return tr('admin.pin_confirm_title');
    }
  }

  String get _stepSubtitle {
    switch (_step) {
      case 0:
        return tr('admin.pin_current_subtitle');
      case 1:
        return tr('admin.pin_setup_subtitle');
      default:
        return tr('admin.pin_confirm_subtitle');
    }
  }

  Future<void> _onDigit(String d) async {
    if (_busy || _activeValue.length >= 4) return;
    setState(() {
      _error = null;
      _activeValue = _activeValue + d;
    });
    if (_activeValue.length < 4) return;

    if (_step < 2) {
      setState(() => _step += 1);
      return;
    }

    if (_first != _confirm) {
      setState(() {
        _error = tr('admin.pin_mismatch');
        _first = '';
        _confirm = '';
        _step = 1;
      });
      return;
    }

    setState(() => _busy = true);
    try {
      await widget.onSubmit(
        _first,
        currentPin: widget.requireCurrentPin ? _current : null,
      );
      if (mounted) setState(() => _busy = false);
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = tr('admin.pin_setup_failed');
          _busy = false;
          _current = '';
          _first = '';
          _confirm = '';
          _step = widget.requireCurrentPin ? 0 : 1;
        });
      }
    }
  }

  void _backspace() {
    if (_busy || _activeValue.isEmpty) return;
    setState(
      () => _activeValue = _activeValue.substring(0, _activeValue.length - 1),
    );
  }

  @override
  Widget build(BuildContext context) {
    final value = _activeValue;
    return Column(
      children: [
        Text(
          _stepTitle,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _stepSubtitle,
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 28),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(4, (i) {
            final filled = i < value.length;
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 8),
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: filled
                    ? AppColors.primary
                    : AppColors.textSecondary.withValues(alpha: 0.25),
              ),
            );
          }),
        ),
        if (_error != null) ...[
          const SizedBox(height: 16),
          Text(
            _error!,
            style: const TextStyle(color: AppColors.error),
            textAlign: TextAlign.center,
          ),
        ],
        const SizedBox(height: 28),
        if (_busy)
          const Padding(
            padding: EdgeInsets.all(24),
            child: CircularProgressIndicator(),
          )
        else
          _PinKeypad(onDigit: _onDigit, onBackspace: _backspace),
      ],
    );
  }
}
