import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:omundu/core/neo/neo_page.dart';

import '../../../core/di/current_user_provider.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/layout/responsive.dart';
import '../../../core/network/api_exceptions.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/model/user_model.dart';

class DeleteAccountView extends ConsumerStatefulWidget {
  const DeleteAccountView({super.key});

  @override
  ConsumerState<DeleteAccountView> createState() => _DeleteAccountViewState();
}

class _DeleteAccountViewState extends ConsumerState<DeleteAccountView> {
  final _otpController = TextEditingController();
  bool _useEmail = true;
  bool _codeRequested = false;
  bool _confirmed = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _otpController.dispose();
    super.dispose();
  }

  bool _usesEmail(UserModel user) =>
      user.hasRealEmail && (_useEmail || !user.hasRealPhone);

  String _identifier(UserModel user) =>
      _usesEmail(user) ? (user.email?.trim() ?? '') : user.phone.trim();

  Future<void> _requestCode(UserModel user) async {
    final repository = ref.read(authRepositoryProvider);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await repository.requestAccountDeletion(
        identifier: _identifier(user),
        isEmail: _usesEmail(user),
      );
      if (!mounted) return;
      setState(() => _codeRequested = true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = _messageFor(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deleteAccount(UserModel user) async {
    final code = _otpController.text.trim();
    if (!_confirmed || code.length != 6) return;
    final repository = ref.read(authRepositoryProvider);
    final authNotifier = ref.read(authStateProvider.notifier);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await repository.confirmAccountDeletion(
        identifier: _identifier(user),
        isEmail: _usesEmail(user),
        otpCode: code,
      );
      await authNotifier.logout();
      if (mounted) context.go(RoutePaths.onboarding);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = _messageFor(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _messageFor(Object error) {
    if (error is ApiException && error.message.trim().isNotEmpty) {
      return error.message;
    }
    return tr('account_deletion.generic_error');
  }

  @override
  Widget build(BuildContext context) {
    final userAsync = ref.watch(currentUserProvider);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: NeoAppBar(
        eyebrow: 'Mon compte',
        title: Text(tr('account_deletion.title')),
      ),
      body: SafeArea(
        child: userAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) =>
              _CenteredMessage(message: tr('account_deletion.profile_error')),
          data: (user) {
            if (user == null) {
              return _CenteredMessage(
                message: tr('account_deletion.profile_error'),
              );
            }
            return _buildForm(context, user);
          },
        ),
      ),
    );
  }

  Widget _buildForm(BuildContext context, UserModel user) {
    final hasEmail = user.hasRealEmail;
    final hasPhone = user.hasRealPhone;
    final usesEmail = _usesEmail(user);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        context.pageHorizontalPadding,
        20,
        context.pageHorizontalPadding,
        40,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('account_deletion.heading'),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: AppColors.primaryDark,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                tr('account_deletion.description'),
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 15,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 22),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                color: AppColors.empowerment.withValues(alpha: 0.08),
                child: Text(
                  tr('account_deletion.warning'),
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    height: 1.45,
                  ),
                ),
              ),
              if (!_codeRequested) ...[
                const SizedBox(height: 24),
                if (hasEmail && hasPhone)
                  SegmentedButton<bool>(
                    segments: [
                      ButtonSegment(
                        value: true,
                        icon: const Icon(Icons.email_outlined),
                        label: Text(tr('account_deletion.email_method')),
                      ),
                      ButtonSegment(
                        value: false,
                        icon: const Icon(Icons.sms_outlined),
                        label: Text(tr('account_deletion.sms_method')),
                      ),
                    ],
                    selected: {usesEmail},
                    onSelectionChanged: _busy
                        ? null
                        : (selection) =>
                              setState(() => _useEmail = selection.first),
                  ),
                const SizedBox(height: 16),
                Text(
                  _identifier(user),
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _busy || (!hasEmail && !hasPhone)
                        ? null
                        : () => _requestCode(user),
                    icon: _busy
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.lock_outline_rounded),
                    label: Text(tr('account_deletion.request_code')),
                  ),
                ),
              ] else ...[
                const SizedBox(height: 24),
                Text(
                  tr(
                    'account_deletion.code_sent',
                    namedArgs: {'destination': _identifier(user)},
                  ),
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _otpController,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  maxLength: 6,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  decoration: InputDecoration(
                    labelText: tr('account_deletion.code_label'),
                    counterText: '',
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 10),
                CheckboxListTile(
                  value: _confirmed,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(tr('account_deletion.confirmation')),
                  onChanged: _busy
                      ? null
                      : (value) => setState(() => _confirmed = value ?? false),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.empowerment,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                    onPressed:
                        _busy || !_confirmed || _otpController.text.length != 6
                        ? null
                        : () => _deleteAccount(user),
                    icon: const Icon(Icons.delete_forever_outlined),
                    label: Text(tr('account_deletion.delete_permanently')),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: _busy
                        ? null
                        : () => setState(() {
                            _codeRequested = false;
                            _confirmed = false;
                            _otpController.clear();
                            _error = null;
                          }),
                    child: Text(tr('account_deletion.change_method')),
                  ),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 14),
                Text(
                  _error!,
                  style: const TextStyle(
                    color: AppColors.empowerment,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CenteredMessage extends StatelessWidget {
  const _CenteredMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(message, textAlign: TextAlign.center),
    ),
  );
}
