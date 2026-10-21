import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/current_user_provider.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/neo/neo.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/router/app_router.dart';
import '../widgets/neo_auth_scaffold.dart';

class SetPasswordView extends ConsumerStatefulWidget {
  const SetPasswordView({super.key});

  @override
  ConsumerState<SetPasswordView> createState() => _SetPasswordViewState();
}

class _SetPasswordViewState extends ConsumerState<SetPasswordView> {
  final _controller = TextEditingController();
  final _confirm = TextEditingController();
  bool _loading = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final password = _controller.text.trim();
    if (password.length < 8) {
      setState(() => _error = 'v2.password_too_short'.tr());
      return;
    }
    if (_confirm.text.trim() != password) {
      setState(() => _error = 'v2.password_mismatch'.tr());
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref
          .read(apiClientProvider)
          .post(ApiEndpoints.passwordSetup, data: {'password': password});
      if (!mounted) return;
      final user = ref.read(currentUserProvider).valueOrNull;
      if (user == null || !user.profileComplete) {
        ref.read(authStateProvider.notifier).setNeedsProfileSetup();
        context.go(RoutePaths.profile);
      } else {
        ref.read(authStateProvider.notifier).setAuthenticated();
        context.go(RoutePaths.home);
      }
    } catch (error) {
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final eye = IconButton(
      icon: Icon(
        _obscure ? Icons.visibility_off : Icons.visibility,
        size: 18,
        color: NeoColors.muted,
      ),
      onPressed: () => setState(() => _obscure = !_obscure),
    );
    return NeoAuthScaffold(
      step: context.tr('common.security'),
      title: 'v2.create_password'.tr(),
      subtitle: 'v2.create_password_help'.tr(),
      children: [
        NeoTextField(
          controller: _controller,
          label: 'v2.password'.tr(),
          obscure: _obscure,
          prefixIcon: Icons.lock_outline,
          suffix: eye,
        ),
        const SizedBox(height: 12),
        NeoTextField(
          controller: _confirm,
          label: 'v2.confirm_password'.tr(),
          obscure: _obscure,
          prefixIcon: Icons.lock_outline,
          onSubmitted: (_) => _save(),
        ),
        if (_error != null) ...[
          const SizedBox(height: 10),
          NeoAuthError(_error!),
        ],
        const SizedBox(height: 18),
        LedgeButton(
          expand: true,
          icon: Icons.check,
          label: _loading ? '…' : 'v2.save'.tr(),
          color: NeoColors.primary,
          ledge: NeoColors.ledgeBlue,
          onPressed: _loading ? () {} : _save,
        ),
      ],
    );
  }
}

class PasswordSettingsView extends ConsumerStatefulWidget {
  const PasswordSettingsView({super.key});

  @override
  ConsumerState<PasswordSettingsView> createState() =>
      _PasswordSettingsViewState();
}

class _PasswordSettingsViewState extends ConsumerState<PasswordSettingsView> {
  final _current = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _hasPassword = true;
  bool _loading = true;
  bool _saving = false;
  bool _obscure = true;
  String? _message;
  bool _success = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _current.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final response = await ref
          .read(apiClientProvider)
          .get(ApiEndpoints.passwordStatus);
      final data = Map<String, dynamic>.from(response.data as Map);
      if (!mounted) return;
      setState(() {
        _hasPassword =
            data['passwordIsSet'] == true || data['password_is_set'] == true;
        _loading = false;
        _loadError = null;
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadError = error.toString();
        });
      }
    }
  }

  Future<void> _changePassword() async {
    final next = _password.text;
    if (next.length < 8) {
      setState(() {
        _message = 'v2.password_too_short'.tr();
        _success = false;
      });
      return;
    }
    if (next != _confirm.text) {
      setState(() {
        _message = 'v2.password_mismatch'.tr();
        _success = false;
      });
      return;
    }
    setState(() => _saving = true);
    try {
      await ref
          .read(apiClientProvider)
          .post(
            ApiEndpoints.passwordChange,
            data: {
              if (_hasPassword) 'current_password': _current.text,
              'password': next,
            },
          );
      _password.clear();
      _confirm.clear();
      _current.clear();
      setState(() {
        _message = 'v2.password_saved'.tr();
        _success = true;
      });
      await _load();
    } catch (error) {
      setState(() {
        _message = error.toString();
        _success = false;
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final eye = IconButton(
      icon: Icon(
        _obscure ? Icons.visibility_off : Icons.visibility,
        size: 18,
        color: NeoColors.muted,
      ),
      onPressed: () => setState(() => _obscure = !_obscure),
    );
    return NeoPageScaffold(
      eyebrow: context.tr('settings.title'),
      title: 'v2.password_settings'.tr(),
      navIndex: 3,
      children: [
        if (_loading)
          const NeoLoadingState()
        else if (_loadError != null)
          NeoErrorState(
            message: _loadError!,
            onRetry: () {
              setState(() => _loading = true);
              _load();
            },
          )
        else
          NeoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const MaquetteDrawerIconBadge(icon: Icons.lock_outline),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'v2.password_change_help'.tr(),
                        style: NeoText.muted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (_hasPassword) ...[
                  NeoTextField(
                    controller: _current,
                    label: 'v2.current_password'.tr(),
                    obscure: _obscure,
                    suffix: eye,
                  ),
                  const SizedBox(height: 10),
                ],
                NeoTextField(
                  controller: _password,
                  label: 'v2.new_password'.tr(),
                  obscure: _obscure,
                  suffix: _hasPassword ? null : eye,
                ),
                const SizedBox(height: 10),
                NeoTextField(
                  controller: _confirm,
                  label: 'v2.confirm_password'.tr(),
                  obscure: _obscure,
                ),
                if (_message != null) ...[
                  const SizedBox(height: 10),
                  NeoStatusPill(
                    label: _message!,
                    tone: _success ? NeoTone.success : NeoTone.danger,
                  ),
                ],
                const SizedBox(height: 14),
                LedgeButton(
                  expand: true,
                  icon: Icons.save_outlined,
                  label: _saving ? '…' : 'v2.save_password'.tr(),
                  color: NeoColors.primary,
                  ledge: NeoColors.ledgeBlue,
                  onPressed: _saving ? () {} : _changePassword,
                ),
              ],
            ),
          ),
      ],
    );
  }
}
