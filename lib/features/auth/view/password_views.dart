import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/current_user_provider.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/neo_widgets.dart';

class SetPasswordView extends ConsumerStatefulWidget {
  const SetPasswordView({super.key});

  @override
  ConsumerState<SetPasswordView> createState() => _SetPasswordViewState();
}

class _SetPasswordViewState extends ConsumerState<SetPasswordView> {
  final _controller = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final password = _controller.text.trim();
    if (password.length < 8) {
      setState(() => _error = 'v2.password_too_short'.tr());
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(apiClientProvider).post(
        ApiEndpoints.passwordSetup,
        data: {'password': password},
      );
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
    return Scaffold(
      backgroundColor: const Color(0xFFF2F5FA),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('v2.create_password'.tr(), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text('v2.create_password_help'.tr()),
              const SizedBox(height: 16),
              TextField(
                controller: _controller,
                obscureText: true,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white,
                  labelText: 'v2.password'.tr(),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!, style: TextStyle(color: AppColors.error)),
              ],
              const Spacer(),
              NeoButton(
                label: _loading ? '...' : 'v2.save'.tr(),
                onPressed: _loading ? null : _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PasswordSettingsView extends ConsumerStatefulWidget {
  const PasswordSettingsView({super.key});

  @override
  ConsumerState<PasswordSettingsView> createState() => _PasswordSettingsViewState();
}

class _PasswordSettingsViewState extends ConsumerState<PasswordSettingsView> {
  final _current = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _hasPassword = true;
  bool _loading = true;
  String? _message;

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
    final response = await ref.read(apiClientProvider).get(ApiEndpoints.passwordStatus);
    final data = Map<String, dynamic>.from(response.data as Map);
    if (!mounted) return;
    setState(() {
      _hasPassword = data['passwordIsSet'] == true || data['password_is_set'] == true;
      _loading = false;
    });
  }

  Future<void> _changePassword() async {
    final next = _password.text;
    if (next.length < 8) {
      setState(() => _message = 'v2.password_too_short'.tr());
      return;
    }
    if (next != _confirm.text) {
      setState(() => _message = 'v2.password_mismatch'.tr());
      return;
    }
    try {
      await ref.read(apiClientProvider).post(
        ApiEndpoints.passwordChange,
        data: {
          if (_hasPassword) 'current_password': _current.text,
          'password': next,
        },
      );
      _password.clear();
      _confirm.clear();
      _current.clear();
      setState(() => _message = 'v2.password_saved'.tr());
      await _load();
    } catch (error) {
      setState(() => _message = error.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('v2.password_settings'.tr())),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text('v2.password_change_help'.tr()),
                if (_hasPassword)
                  TextField(
                    controller: _current,
                    obscureText: true,
                    decoration: InputDecoration(labelText: 'v2.current_password'.tr()),
                  ),
                TextField(
                  controller: _password,
                  obscureText: true,
                  decoration: InputDecoration(labelText: 'v2.new_password'.tr()),
                ),
                TextField(
                  controller: _confirm,
                  obscureText: true,
                  decoration: InputDecoration(labelText: 'v2.confirm_password'.tr()),
                ),
                const SizedBox(height: 8),
                NeoButton(label: 'v2.save_password'.tr(), onPressed: _changePassword),
                if (_message != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_message!)),
              ],
            ),
    );
  }
}
