import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/neo/neo.dart';
import '../../../core/router/app_router.dart';
import '../../admin/model/admin_models.dart';
import '../../admin/provider/admin_provider.dart';
import '../../auth/model/user_model.dart';
import '../hq_common.dart';
import '../widgets/user_form_drawer.dart';

/// Comptes du réseau : recherche, filtres, création, modification, suspension, suppression.
class HqUsersView extends ConsumerStatefulWidget {
  const HqUsersView({super.key, this.initialCity});

  final String? initialCity;

  @override
  ConsumerState<HqUsersView> createState() => _HqUsersViewState();
}

class _HqUsersViewState extends ConsumerState<HqUsersView> {
  var _search = '';
  UserRole? _role;
  String? _status;
  bool? _offline;
  late String? _city = widget.initialCity;
  String? _busyId;

  AdminUsersQuery get _query => (
    search: _search,
    role: _role,
    status: _status,
    offlineManaged: _offline,
    city: _city,
  );

  void _refresh() {
    ref
      ..invalidate(adminUsersProvider)
      ..invalidate(adminUserCitiesProvider);
  }

  Future<void> _edit([AdminUserModel? user]) async {
    final saved = await showUserFormDrawer(context, user: user);
    if (saved) _refresh();
  }

  Future<void> _toggleSuspension(AdminUserModel user) async {
    final suspend = !user.isSuspended;
    final ok = await showNeoConfirm(
      context,
      title: context.tr(
        suspend ? 'admin.users_suspend_named' : 'admin.users_reactivate_named',
        namedArgs: {'name': user.title},
      ),
      message: context.tr(
        suspend
            ? 'admin.users_suspend_message'
            : 'admin.users_reactivate_message',
      ),
      danger: suspend,
      confirmLabel: context.tr(
        suspend ? 'admin.users_suspend' : 'admin.users_reactivate',
      ),
      icon: Icons.lock_open,
    );
    if (!ok || !mounted) return;
    final token = await hqStepUp(
      context,
      ref,
      title: context.tr(
        suspend ? 'admin.users_suspend' : 'admin.users_reactivate',
      ),
    );
    if (token == null || !mounted) return;
    setState(() => _busyId = user.id);
    try {
      await ref
          .read(adminRepositoryProvider)
          .updateAdminUser(
            user.id,
            isBanned: suspend,
            isActive: !suspend,
            stepUpToken: token,
          );
      _refresh();
      if (mounted) {
        showMaquetteToast(
          context,
          context.tr(
            suspend
                ? 'admin.users_suspended_success'
                : 'admin.users_reactivated_success',
          ),
          icon: Icons.task_alt,
        );
      }
    } catch (e) {
      if (mounted) {
        showMaquetteToast(
          context,
          context.tr(
            'admin.users_action_error_details',
            namedArgs: {'error': '$e'},
          ),
          icon: Icons.error_outline,
        );
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _delete(AdminUserModel user) async {
    final ok = await showNeoConfirm(
      context,
      title: context.tr(
        'admin.users_delete_named',
        namedArgs: {'name': user.title},
      ),
      message: context.tr('admin.users_delete_permanent_message'),
      danger: true,
      confirmLabel: context.tr('admin.users_delete_confirm_action'),
    );
    if (!ok || !mounted) return;
    final token = await hqStepUp(
      context,
      ref,
      title: context.tr('admin.users_delete_confirm_action'),
    );
    if (token == null || !mounted) return;
    setState(() => _busyId = user.id);
    try {
      await ref
          .read(adminRepositoryProvider)
          .deleteAdminUser(user.id, stepUpToken: token);
      _refresh();
      if (mounted) {
        showMaquetteToast(
          context,
          context.tr('admin.users_deleted_permanently'),
          icon: Icons.delete_outline,
        );
      }
    } catch (e) {
      if (mounted) {
        showMaquetteToast(
          context,
          context.tr('admin.users_delete_failed', namedArgs: {'error': '$e'}),
          icon: Icons.error_outline,
        );
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(adminUsersProvider(_query));
    final cities =
        ref.watch(adminUserCitiesProvider).valueOrNull ?? const <String>[];
    final users = async.valueOrNull ?? const <AdminUserModel>[];
    return NeoPageScaffold(
      eyebrow: context.tr('admin.users_network'),
      title: context.tr('admin.users_title'),
      subtitle: async.hasValue
          ? context.tr(
              'admin.users_count',
              namedArgs: {'count': '${users.length}'},
            )
          : null,
      navIndex: 2,
      onRefresh: () async => _refresh(),
      actions: [
        NeoIconButton(
          icon: Icons.cloud_off_outlined,
          tooltip: context.tr('admin.mentees_offline_title'),
          onTap: () => context.push(RoutePaths.offlineLearners),
        ),
        NeoIconButton(
          icon: Icons.person_add_alt_1,
          tooltip: context.tr('admin.users_create_title'),
          onTap: _edit,
        ),
      ],
      children: [
        NeoSearchField(
          hint: context.tr('admin.users_search_hint'),
          onChanged: (v) => setState(() => _search = v.trim()),
        ),
        NeoCard(
          padding: const EdgeInsets.all(10),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: NeoDropdown<UserRole?>(
                      value: _role,
                      items: const [null, ...UserRole.values],
                      labelBuilder: (r) => r == null
                          ? context.tr('admin.users_filter_all_roles')
                          : r.label,
                      onChanged: (v) => setState(() => _role = v),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: NeoDropdown<String?>(
                      value: _city,
                      items: [null, ...cities],
                      labelBuilder: (c) =>
                          c ?? context.tr('admin.users_filter_all_cities'),
                      onChanged: (v) => setState(() => _city = v),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              NeoFilterChips<String?>(
                value: _status,
                options: {
                  null: context.tr('admin.users_filter_all_statuses'),
                  'active': context.tr('admin.users_status_active'),
                  'suspended': context.tr('admin.users_status_suspended'),
                  'inactive': context.tr('admin.users_status_inactive'),
                },
                onChanged: (v) => setState(() => _status = v),
              ),
              const SizedBox(height: 6),
              NeoFilterChips<bool?>(
                value: _offline,
                options: {
                  null: context.tr('admin.users_filter_all_offline'),
                  true: context.tr('admin.users_filter_offline_yes'),
                  false: context.tr('admin.users_filter_offline_no'),
                },
                onChanged: (v) => setState(() => _offline = v),
              ),
            ],
          ),
        ),
        if (async.isLoading && users.isEmpty)
          const NeoLoadingState()
        else if (async.hasError && users.isEmpty)
          NeoErrorState(message: '${async.error}', onRetry: _refresh)
        else if (users.isEmpty)
          NeoEmptyState(
            icon: Icons.person_search,
            title: context.tr('admin.users_empty_title'),
            message: context.tr('admin.users_empty'),
          )
        else
          for (final user in users)
            NeoCard(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      NeoInitials(
                        user.title,
                        photoUrl: user.photoUrl,
                        color: user.isSuspended
                            ? NeoColors.faint
                            : NeoColors.primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(user.title, style: NeoText.strong),
                            Text(
                              [
                                user.phoneNumber,
                                if (user.email.isNotEmpty) user.email,
                                if (user.city.isNotEmpty) user.city,
                              ].join(' · '),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: NeoText.muted,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      NeoStatusPill(label: user.role.label, tone: NeoTone.info),
                      NeoStatusPill(
                        label: context.tr(
                          user.isSuspended
                              ? 'admin.users_status_suspended'
                              : (user.isActive
                                    ? 'admin.users_status_active'
                                    : 'admin.users_status_inactive'),
                        ),
                        tone: user.isSuspended
                            ? NeoTone.danger
                            : (user.isActive
                                  ? NeoTone.success
                                  : NeoTone.warning),
                      ),
                      if (user.isOfflineManaged)
                        NeoStatusPill(
                          label: context.tr('admin.users_filter_offline_yes'),
                        ),
                      if (!user.profileComplete)
                        NeoStatusPill(
                          label: context.tr('admin.users_status_incomplete'),
                          tone: NeoTone.warning,
                        ),
                      if (user.supervisedMentorIds.isNotEmpty)
                        NeoStatusPill(
                          label: context.tr(
                            'admin.users_supervised_mentors_count',
                            namedArgs: {
                              'count': '${user.supervisedMentorIds.length}',
                            },
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_busyId == user.id)
                    const LinearProgressIndicator(minHeight: 3)
                  else
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        NeoChip(
                          label: context.tr('common.edit'),
                          icon: Icons.edit_outlined,
                          compact: true,
                          onTap: () => _edit(user),
                        ),
                        NeoChip(
                          label: context.tr(
                            user.isSuspended
                                ? 'admin.users_reactivate'
                                : 'admin.users_suspend',
                          ),
                          icon: user.isSuspended
                              ? Icons.lock_open
                              : Icons.block,
                          compact: true,
                          alert: !user.isSuspended,
                          onTap: () => _toggleSuspension(user),
                        ),
                        NeoChip(
                          label: context.tr('common.delete'),
                          icon: Icons.delete_outline,
                          compact: true,
                          signal: true,
                          onTap: () => _delete(user),
                        ),
                      ],
                    ),
                ],
              ),
            ),
      ],
    );
  }
}
