library;

import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/admin_pin_pad.dart';
import '../../../core/network/api_exceptions.dart';
import '../../../core/auth/admin_pin_service.dart';
import '../../../core/layout/responsive.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/model/user_model.dart';
import '../model/admin_models.dart';
import '../provider/admin_provider.dart';
import '../widgets/admin_back_button.dart';

class AdminUsersView extends ConsumerStatefulWidget {
  const AdminUsersView({super.key, this.initialCity});

  /// Pré-sélection du filtre ville (ex. clic sur un secteur depuis Réseau HQ).
  final String? initialCity;

  @override
  ConsumerState<AdminUsersView> createState() => _AdminUsersViewState();
}

class _AdminUsersViewState extends ConsumerState<AdminUsersView> {
  final _searchController = TextEditingController();
  UserRole? _roleFilter;
  String? _statusFilter;
  bool? _offlineManagedFilter;
  late String? _cityFilter;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final seed = widget.initialCity?.trim();
    _cityFilter = seed != null && seed.isNotEmpty ? seed : null;
  }

  AdminUsersQuery get _query => (
    search: _searchController.text.trim(),
    role: _roleFilter,
    status: _statusFilter,
    offlineManaged: _offlineManagedFilter,
    city: _cityFilter,
  );

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final usersAsync = ref.watch(adminUsersProvider(_query));
    final cities = ref.watch(adminUserCitiesProvider).value ?? const <String>[];
    final cityOptions = [
      if (_cityFilter != null &&
          _cityFilter!.isNotEmpty &&
          !cities.contains(_cityFilter))
        _cityFilter!,
      ...cities,
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(tr('admin.users_title')),
        backgroundColor: AppColors.background,
        leading: const AdminBackButton(),
        actions: [
          TextButton(
            onPressed: () => context.push(RoutePaths.offlineLearners),
            child: Text(tr('offline_learners.short_title')),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isSaving ? null : _showCreateUserDialog,
        icon: const Icon(Icons.person_add_alt_1),
        label: Text(tr('admin.users_create')),
      ),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppColors.background,
              AppColors.surfaceTint,
              AppColors.backgroundWarm,
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: usersAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) => _UsersError(
            message: tr('admin.users_error'),
            onRetry: () => ref.invalidate(adminUsersProvider(_query)),
          ),
          data: (users) => RefreshIndicator(
            onRefresh: () async {
              ref
                ..invalidate(adminUserCitiesProvider)
                ..invalidate(adminUsersProvider(_query));
              await ref.read(adminUsersProvider(_query).future);
            },
            child: ResponsivePageScroll(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _UsersHeader(users: users),
                  const SizedBox(height: 16),
                  _UsersFilters(
                    searchController: _searchController,
                    roleFilter: _roleFilter,
                    statusFilter: _statusFilter,
                    offlineManagedFilter: _offlineManagedFilter,
                    cityFilter: _cityFilter,
                    cities: cityOptions,
                    onSearchChanged: (_) => setState(() {}),
                    onRoleChanged: (role) => setState(() => _roleFilter = role),
                    onStatusChanged: (status) =>
                        setState(() => _statusFilter = status),
                    onOfflineManagedChanged: (value) =>
                        setState(() => _offlineManagedFilter = value),
                    onCityChanged: (city) => setState(() => _cityFilter = city),
                  ),
                  const SizedBox(height: 16),
                  if (users.isEmpty)
                    _EmptyUsers(onCreate: _showCreateUserDialog)
                  else
                    ...users.map(
                      (user) => _AdminUserTile(
                        user: user,
                        isSaving: _isSaving,
                        onEdit: () => _showUserDialog(user: user),
                        onToggleSuspension: () => _toggleSuspension(user),
                        onDelete: () => _confirmDelete(user),
                      ),
                    ),
                  const SizedBox(height: 88),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showCreateUserDialog() => _showUserDialog();

  Future<void> _showUserDialog({AdminUserModel? user}) async {
    final result = await showDialog<_AdminUserFormResult>(
      context: context,
      builder: (context) => _AdminUserDialog(user: user),
    );
    if (result == null) return;

    final confirmed = await _confirmWithToast(
      message: user == null
          ? tr(
              'admin.users_create_confirm',
              namedArgs: {'name': result.displayName},
            )
          : tr('admin.users_update_confirm', namedArgs: {'name': user.title}),
      actionLabel: user == null
          ? tr('admin.users_confirm_create')
          : tr('admin.users_confirm_update'),
      color: user == null ? AppColors.success : AppColors.info,
    );
    if (!confirmed || !mounted) return;

    if (user != null) {
      final stepUp = await ensureAdminStepUp(
        context,
        ref.read(adminPinServiceProvider),
      );
      if (stepUp == null || !mounted) return;
      setState(() => _isSaving = true);
      try {
        final repository = ref.read(adminRepositoryProvider);
        await repository.updateAdminUser(
          user.id,
          phoneNumber: result.phoneNumber,
          displayName: result.displayName,
          role: result.role,
          email: result.email,
          firstName: result.firstName,
          lastName: result.lastName,
          isBanned: result.isBanned,
          isActive: result.isActive,
          profileComplete: result.profileComplete,
          supervisedMentorIds: result.role == UserRole.sectorChief
              ? result.supervisedMentorIds
              : const [],
          stepUpToken: stepUp,
        );
        ref.invalidate(adminUsersProvider(_query));
        if (!mounted) return;
        _showActionToast(tr('admin.users_saved'), color: AppColors.success);
      } on ApiException catch (error) {
        if (!mounted) return;
        _showActionToast(error.message, color: AppColors.error);
      } catch (_) {
        if (!mounted) return;
        _showActionToast(
          tr('admin.users_action_error'),
          color: AppColors.error,
        );
      } finally {
        if (mounted) setState(() => _isSaving = false);
      }
      return;
    }

    final stepUp = await ensureAdminStepUp(
      context,
      ref.read(adminPinServiceProvider),
    );
    if (stepUp == null || !mounted) return;

    setState(() => _isSaving = true);
    try {
      final repository = ref.read(adminRepositoryProvider);
      await repository.createAdminUser(
        phoneNumber: result.phoneNumber,
        displayName: result.displayName,
        role: result.role,
        email: result.email,
        firstName: result.firstName,
        lastName: result.lastName,
        supervisedMentorIds: result.supervisedMentorIds,
        stepUpToken: stepUp,
      );
      ref.invalidate(adminUsersProvider(_query));
      if (!mounted) return;
      _showActionToast(tr('admin.users_saved'), color: AppColors.success);
    } catch (_) {
      if (!mounted) return;
      _showActionToast(tr('admin.users_action_error'), color: AppColors.error);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _toggleSuspension(AdminUserModel user) async {
    final willReactivate = user.isSuspended;
    final confirmed = await _confirmWithToast(
      message: willReactivate
          ? tr(
              'admin.users_reactivate_confirm',
              namedArgs: {'name': user.title},
            )
          : tr('admin.users_suspend_confirm', namedArgs: {'name': user.title}),
      actionLabel: willReactivate
          ? tr('admin.users_confirm_reactivate')
          : tr('admin.users_confirm_suspend'),
      color: willReactivate ? AppColors.success : AppColors.warning,
    );
    if (!confirmed || !mounted) return;

    final stepUp = await ensureAdminStepUp(
      context,
      ref.read(adminPinServiceProvider),
    );
    if (stepUp == null || !mounted) return;

    setState(() => _isSaving = true);
    try {
      await ref
          .read(adminRepositoryProvider)
          .updateAdminUser(
            user.id,
            isBanned: !user.isSuspended,
            isActive: user.isSuspended,
            stepUpToken: stepUp,
          );
      ref.invalidate(adminUsersProvider(_query));
      if (!mounted) return;
      _showActionToast(tr('admin.users_saved'), color: AppColors.success);
    } catch (_) {
      if (!mounted) return;
      _showActionToast(tr('admin.users_action_error'), color: AppColors.error);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _confirmDelete(AdminUserModel user) async {
    final confirmed = await _confirmWithToast(
      message: tr(
        'admin.users_delete_confirm',
        namedArgs: {'name': user.title},
      ),
      actionLabel: tr('admin.users_confirm_delete'),
      color: AppColors.error,
    );
    if (!confirmed || !mounted) return;

    final stepUp = await ensureAdminStepUp(
      context,
      ref.read(adminPinServiceProvider),
    );
    if (stepUp == null || !mounted) return;

    setState(() => _isSaving = true);
    try {
      await ref
          .read(adminRepositoryProvider)
          .deleteAdminUser(user.id, stepUpToken: stepUp);
      ref.invalidate(adminUsersProvider(_query));
      if (!mounted) return;
      _showActionToast(tr('admin.users_deleted'), color: AppColors.success);
    } catch (_) {
      if (!mounted) return;
      _showActionToast(tr('admin.users_action_error'), color: AppColors.error);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<bool> _confirmWithToast({
    required String message,
    required String actionLabel,
    required Color color,
  }) async {
    final completer = Completer<bool>();
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();

    final controller = messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 8),
        action: SnackBarAction(
          label: actionLabel,
          textColor: color,
          onPressed: () {
            if (!completer.isCompleted) completer.complete(true);
          },
        ),
      ),
    );

    unawaited(
      controller.closed.then((_) {
        if (!completer.isCompleted) completer.complete(false);
      }),
    );

    return completer.future;
  }

  void _showActionToast(String message, {required Color color}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: color,
        ),
      );
  }
}

class _UsersHeader extends StatelessWidget {
  const _UsersHeader({required this.users});

  final List<AdminUserModel> users;

  @override
  Widget build(BuildContext context) {
    final suspended = users.where((user) => user.isSuspended).length;
    final admins = users
        .where(
          (user) =>
              user.role == UserRole.adminHq || user.role == UserRole.superAdmin,
        )
        .length;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('admin.users_header_title'),
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            tr('admin.users_header_subtitle'),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Colors.white.withValues(alpha: 0.88),
            ),
          ),
          const SizedBox(height: 16),
          ResponsiveWrapGrid(
            minItemWidth: 110,
            maxColumns: 3,
            children: [
              _UserMetric(
                label: tr('admin.users_total'),
                value: '${users.length}',
              ),
              _UserMetric(label: tr('admin.users_admins'), value: '$admins'),
              _UserMetric(
                label: tr('admin.users_suspended'),
                value: '$suspended',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _UserMetric extends StatelessWidget {
  const _UserMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: Colors.white.withValues(alpha: 0.86),
          ),
        ),
      ],
    ),
  );
}

class _UsersFilters extends StatelessWidget {
  const _UsersFilters({
    required this.searchController,
    required this.roleFilter,
    required this.statusFilter,
    required this.offlineManagedFilter,
    required this.cityFilter,
    required this.cities,
    required this.onSearchChanged,
    required this.onRoleChanged,
    required this.onStatusChanged,
    required this.onOfflineManagedChanged,
    required this.onCityChanged,
  });

  final TextEditingController searchController;
  final UserRole? roleFilter;
  final String? statusFilter;
  final bool? offlineManagedFilter;
  final String? cityFilter;
  final List<String> cities;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<UserRole?> onRoleChanged;
  final ValueChanged<String?> onStatusChanged;
  final ValueChanged<bool?> onOfflineManagedChanged;
  final ValueChanged<String?> onCityChanged;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      TextField(
        controller: searchController,
        onChanged: onSearchChanged,
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search),
          hintText: tr('admin.users_search_hint'),
          filled: true,
          fillColor: AppColors.surface,
        ),
      ),
      const SizedBox(height: 12),
      ResponsiveWrapGrid(
        minItemWidth: 150,
        maxColumns: 3,
        children: [
          DropdownButtonFormField<UserRole?>(
            initialValue: roleFilter,
            decoration: InputDecoration(
              labelText: tr('admin.users_filter_role'),
              filled: true,
              fillColor: AppColors.surface,
            ),
            items: [
              DropdownMenuItem<UserRole?>(
                child: Text(tr('admin.users_filter_all_roles')),
              ),
              ...UserRole.values.map(
                (role) => DropdownMenuItem<UserRole?>(
                  value: role,
                  child: Text(role.label),
                ),
              ),
            ],
            onChanged: onRoleChanged,
          ),
          DropdownButtonFormField<String?>(
            initialValue: statusFilter,
            decoration: InputDecoration(
              labelText: tr('admin.users_filter_status'),
              filled: true,
              fillColor: AppColors.surface,
            ),
            items: [
              DropdownMenuItem<String?>(
                child: Text(tr('admin.users_filter_all_statuses')),
              ),
              DropdownMenuItem(
                value: 'active',
                child: Text(tr('admin.users_status_active')),
              ),
              DropdownMenuItem(
                value: 'suspended',
                child: Text(tr('admin.users_status_suspended')),
              ),
              DropdownMenuItem(
                value: 'inactive',
                child: Text(tr('admin.users_status_inactive')),
              ),
            ],
            onChanged: onStatusChanged,
          ),
          DropdownButtonFormField<bool?>(
            initialValue: offlineManagedFilter,
            decoration: InputDecoration(
              labelText: tr('admin.users_filter_offline'),
              filled: true,
              fillColor: AppColors.surface,
            ),
            items: [
              DropdownMenuItem<bool?>(
                child: Text(tr('admin.users_filter_all_offline')),
              ),
              DropdownMenuItem(
                value: true,
                child: Text(tr('admin.users_filter_offline_yes')),
              ),
              DropdownMenuItem(
                value: false,
                child: Text(tr('admin.users_filter_offline_no')),
              ),
            ],
            onChanged: onOfflineManagedChanged,
          ),
          DropdownButtonFormField<String?>(
            key: ValueKey('city-${cityFilter ?? ''}-${cities.length}'),
            initialValue: cities.contains(cityFilter) ? cityFilter : null,
            decoration: InputDecoration(
              labelText: tr('admin.users_filter_city'),
              filled: true,
              fillColor: AppColors.surface,
            ),
            items: [
              DropdownMenuItem<String?>(
                child: Text(tr('admin.users_filter_all_cities')),
              ),
              ...cities.map(
                (city) => DropdownMenuItem<String?>(
                  value: city,
                  child: Text(city),
                ),
              ),
            ],
            onChanged: onCityChanged,
          ),
        ],
      ),
    ],
  );
}

class _AdminUserTile extends StatelessWidget {
  const _AdminUserTile({
    required this.user,
    required this.isSaving,
    required this.onEdit,
    required this.onToggleSuspension,
    required this.onDelete,
  });

  final AdminUserModel user;
  final bool isSaving;
  final VoidCallback onEdit;
  final VoidCallback onToggleSuspension;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.primary.withValues(alpha: 0.08)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 24,
              backgroundImage: user.photoUrl.isEmpty
                  ? null
                  : NetworkImage(user.photoUrl),
              child: user.photoUrl.isEmpty ? const Icon(Icons.person) : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    user.email.isNotEmpty ? user.email : user.phoneNumber,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  if (user.city.isNotEmpty || user.countryCode.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      [
                        user.city,
                        user.countryCode,
                      ].where((value) => value.isNotEmpty).join(', '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _UserBadge(label: user.role.label, color: _roleColor(user.role)),
            _UserBadge(
              label: tr(user.statusKey),
              color: user.isSuspended ? AppColors.error : AppColors.success,
            ),
            if (user.profileComplete)
              _UserBadge(
                label: tr('admin.users_profile_complete'),
                color: AppColors.info,
              ),
            if (user.isOfflineManaged)
              _UserBadge(
                label: tr('admin.users_offline_managed'),
                color: AppColors.primary,
              ),
            if (user.role == UserRole.sectorChief)
              _UserBadge(
                label: tr(
                  'admin.users_supervised_mentors_count',
                  namedArgs: {
                    'count': user.supervisedMentorIds.length.toString(),
                  },
                ),
                color: AppColors.purple,
              ),
          ],
        ),
        const SizedBox(height: 12),
        _UserActionBar(
          user: user,
          isSaving: isSaving,
          onEdit: onEdit,
          onToggleSuspension: onToggleSuspension,
          onDelete: onDelete,
        ),
      ],
    ),
  );
}

class _UserActionBar extends StatelessWidget {
  const _UserActionBar({
    required this.user,
    required this.isSaving,
    required this.onEdit,
    required this.onToggleSuspension,
    required this.onDelete,
  });

  final AdminUserModel user;
  final bool isSaving;
  final VoidCallback onEdit;
  final VoidCallback onToggleSuspension;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final actions = [
      _UserActionButton(
        label: tr('admin.users_edit'),
        icon: Icons.edit_outlined,
        color: AppColors.info,
        onPressed: isSaving ? null : onEdit,
      ),
      _UserActionButton(
        label: user.isSuspended
            ? tr('admin.users_reactivate')
            : tr('admin.users_suspend'),
        icon: user.isSuspended ? Icons.lock_open : Icons.block,
        color: user.isSuspended ? AppColors.success : AppColors.warning,
        onPressed: isSaving ? null : onToggleSuspension,
      ),
      _UserActionButton(
        label: tr('admin.users_delete'),
        icon: Icons.delete_outline,
        color: AppColors.error,
        filled: true,
        onPressed: isSaving ? null : onDelete,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 640
            ? 3
            : width >= 420
            ? 2
            : 1;
        const spacing = 8.0;
        final itemWidth = columns == 1
            ? width
            : (width - (spacing * (columns - 1))) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final action in actions)
              SizedBox(width: itemWidth, child: action),
          ],
        );
      },
    );
  }
}

class _UserActionButton extends StatelessWidget {
  const _UserActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onPressed,
    this.filled = false,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback? onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final style = filled
        ? FilledButton.styleFrom(
            backgroundColor: color,
            foregroundColor: Colors.white,
            disabledBackgroundColor: color.withValues(alpha: 0.22),
            disabledForegroundColor: Colors.white.withValues(alpha: 0.72),
            minimumSize: const Size.fromHeight(44),
            padding: const EdgeInsets.symmetric(horizontal: 12),
          )
        : OutlinedButton.styleFrom(
            foregroundColor: color,
            backgroundColor: color.withValues(alpha: 0.08),
            disabledForegroundColor: color.withValues(alpha: 0.42),
            side: BorderSide(color: color.withValues(alpha: 0.42)),
            minimumSize: const Size.fromHeight(44),
            padding: const EdgeInsets.symmetric(horizontal: 12),
          );

    final child = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.center,
    );

    return filled
        ? FilledButton.icon(
            onPressed: onPressed,
            icon: Icon(icon, size: 18),
            label: child,
            style: style,
          )
        : OutlinedButton.icon(
            onPressed: onPressed,
            icon: Icon(icon, size: 18),
            label: child,
            style: style,
          );
  }
}

Color _roleColor(UserRole role) {
  switch (role) {
    case UserRole.superAdmin:
      return AppColors.purple;
    case UserRole.adminHq:
      return AppColors.primary;
    case UserRole.sectorChief:
      return AppColors.orange;
    case UserRole.regionalDirector:
      return AppColors.primaryDeep;
    case UserRole.mentor:
      return AppColors.info;
    case UserRole.mentee:
      return AppColors.brown;
  }
}

class _UserBadge extends StatelessWidget {
  const _UserBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: color,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}

class _EmptyUsers extends StatelessWidget {
  const _EmptyUsers({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      children: [
        const Icon(Icons.people_outline, size: 44, color: AppColors.textHint),
        const SizedBox(height: 12),
        Text(
          tr('admin.users_empty'),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: onCreate,
          icon: const Icon(Icons.person_add_alt_1),
          label: Text(tr('admin.users_create')),
        ),
      ],
    ),
  );
}

class _UsersError extends StatelessWidget {
  const _UsersError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 48, color: AppColors.error),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(onPressed: onRetry, child: Text(tr('common.retry'))),
        ],
      ),
    ),
  );
}

class _AdminUserDialog extends ConsumerStatefulWidget {
  const _AdminUserDialog({this.user});

  final AdminUserModel? user;

  @override
  ConsumerState<_AdminUserDialog> createState() => _AdminUserDialogState();
}

class _AdminUserDialogState extends ConsumerState<_AdminUserDialog> {
  final _formKey = GlobalKey<FormState>();
  final _mentorAssignmentKey = GlobalKey<FormFieldState<Set<String>>>();
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _displayNameController;
  late final TextEditingController _firstNameController;
  late final TextEditingController _lastNameController;
  late UserRole _role;
  late bool _isBanned;
  late bool _isActive;
  late bool _profileComplete;
  late Set<String> _selectedMentorIds;

  @override
  void initState() {
    super.initState();
    final user = widget.user;
    _phoneController = TextEditingController(text: user?.phoneNumber ?? '');
    _emailController = TextEditingController(text: user?.email ?? '');
    _displayNameController = TextEditingController(
      text: user?.displayName ?? '',
    );
    _firstNameController = TextEditingController(text: user?.firstName ?? '');
    _lastNameController = TextEditingController(text: user?.lastName ?? '');
    _role = user?.role ?? UserRole.mentee;
    _isBanned = user?.isBanned ?? false;
    _isActive = user?.isActive ?? true;
    _profileComplete = user?.profileComplete ?? false;
    _selectedMentorIds = {...?user?.supervisedMentorIds};
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _emailController.dispose();
    _displayNameController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    super.dispose();
  }

  bool _isAssignableMentor(MentorStatsModel mentor) {
    final role = mentor.role.trim().toUpperCase();
    if (role.isNotEmpty && role != 'MENTOR') return false;
    final email = mentor.email.trim().toLowerCase();
    if (email == 'reviewer@test.com' || email == 'review@test.com') {
      return false;
    }
    final selfId = widget.user?.id;
    if (selfId != null && selfId.isNotEmpty && mentor.userId == selfId) {
      return false;
    }
    return true;
  }

  Future<void> _selectSupervisedMentors() async {
    List<MentorStatsModel> mentors;
    try {
      mentors = await ref
          .read(adminRepositoryProvider)
          .getMentorsStats(excludeUserId: widget.user?.id);
      mentors = mentors.where(_isAssignableMentor).toList();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('admin.users_mentors_load_error'))),
      );
      return;
    }
    if (!mounted) return;

    final draft = <String>{..._selectedMentorIds};
    final searchController = TextEditingController();
    var query = '';
    String? placeFilter;
    final selected = await showDialog<Set<String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          final places =
              mentors
                  .map((mentor) => mentor.placeLabel)
                  .where((place) => place.isNotEmpty)
                  .toSet()
                  .toList()
                ..sort();
          final filtered = mentors.where((mentor) {
            if (placeFilter != null &&
                mentor.placeLabel.toLowerCase() != placeFilter!.toLowerCase()) {
              return false;
            }
            final normalized = query.toLowerCase();
            return normalized.isEmpty ||
                mentor.name.toLowerCase().contains(normalized) ||
                (mentor.phone ?? '').toLowerCase().contains(normalized) ||
                mentor.placeLabel.toLowerCase().contains(normalized);
          }).toList();
          return AlertDialog(
            title: Text(tr('admin.users_assign_mentors')),
            content: SizedBox(
              width: 520,
              height: 460,
              child: Column(
                children: [
                  TextField(
                    controller: searchController,
                    decoration: InputDecoration(
                      hintText: tr('admin.users_search_mentor'),
                      prefixIcon: const Icon(Icons.search),
                    ),
                    onChanged: (value) =>
                        setDialogState(() => query = value.trim()),
                  ),
                  if (places.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String?>(
                      key: ValueKey(placeFilter),
                      initialValue: places.contains(placeFilter)
                          ? placeFilter
                          : null,
                      decoration: InputDecoration(
                        labelText: tr('admin.users_filter_city'),
                      ),
                      items: [
                        DropdownMenuItem<String?>(
                          child: Text(tr('admin.users_filter_all_cities')),
                        ),
                        ...places.map(
                          (place) => DropdownMenuItem<String?>(
                            value: place,
                            child: Text(place),
                          ),
                        ),
                      ],
                      onChanged: (value) =>
                          setDialogState(() => placeFilter = value),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Expanded(
                    child: filtered.isEmpty
                        ? Center(
                            child: Text(tr('admin.users_no_mentor_available')),
                          )
                        : ListView.builder(
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final mentor = filtered[index];
                              final checked = draft.contains(mentor.mentorId);
                              final subtitle = [
                                if (mentor.phone?.isNotEmpty == true)
                                  mentor.phone!,
                                if (mentor.placeLabel.isNotEmpty)
                                  mentor.placeLabel,
                              ].join(' · ');
                              return CheckboxListTile(
                                value: checked,
                                title: Text(mentor.name),
                                subtitle: subtitle.isEmpty
                                    ? null
                                    : Text(subtitle),
                                onChanged: (value) {
                                  setDialogState(() {
                                    if (value == true) {
                                      draft.add(mentor.mentorId);
                                    } else {
                                      draft.remove(mentor.mentorId);
                                    }
                                  });
                                },
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: Text(tr('common.cancel')),
              ),
              FilledButton(
                onPressed: () =>
                    Navigator.pop(dialogContext, <String>{...draft}),
                child: Text(tr('common.confirm')),
              ),
            ],
          );
        },
      ),
    );
    searchController.dispose();

    if (selected == null || !mounted) return;
    setState(() => _selectedMentorIds = selected);
    _mentorAssignmentKey.currentState?.didChange(selected);
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.user != null;

    return LayoutBuilder(
      builder: (context, constraints) {
        final dialogWidth = constraints.maxWidth < 560
            ? constraints.maxWidth - 28
            : 520.0;
        return AlertDialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 20,
          ),
          title: Text(
            isEditing
                ? tr('admin.users_edit_title')
                : tr('admin.users_create_title'),
          ),
          content: SizedBox(
            width: dialogWidth.clamp(280, 520),
            child: SingleChildScrollView(
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: _displayNameController,
                      decoration: InputDecoration(
                        labelText: tr('admin.users_display_name'),
                      ),
                      validator: (value) =>
                          (value == null || value.trim().isEmpty)
                          ? tr('admin.users_required')
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _phoneController,
                      decoration: InputDecoration(
                        labelText: tr('admin.users_phone'),
                      ),
                      validator: (value) =>
                          (value == null || value.trim().isEmpty)
                          ? tr('admin.users_required')
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _emailController,
                      decoration: InputDecoration(
                        labelText: tr('admin.users_email_optional'),
                      ),
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 12),
                    ResponsiveWrapGrid(
                      minItemWidth: 170,
                      maxColumns: 2,
                      children: [
                        TextFormField(
                          controller: _firstNameController,
                          decoration: InputDecoration(
                            labelText: tr('admin.users_first_name'),
                          ),
                        ),
                        TextFormField(
                          controller: _lastNameController,
                          decoration: InputDecoration(
                            labelText: tr('admin.users_last_name'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<UserRole>(
                      initialValue: _role,
                      decoration: InputDecoration(
                        labelText: tr('admin.users_role'),
                      ),
                      items: UserRole.values
                          .map(
                            (role) => DropdownMenuItem(
                              value: role,
                              child: Text(role.label),
                            ),
                          )
                          .toList(),
                      onChanged: (role) {
                        if (role == null) return;
                        setState(() {
                          _role = role;
                          if (role == UserRole.sectorChief &&
                              widget.user?.role != UserRole.sectorChief) {
                            _profileComplete = false;
                          }
                        });
                      },
                    ),
                    if (_role == UserRole.sectorChief) ...[
                      const SizedBox(height: 12),
                      FormField<Set<String>>(
                        key: _mentorAssignmentKey,
                        initialValue: _selectedMentorIds,
                        validator: (value) => value == null || value.isEmpty
                            ? tr('admin.users_mentor_assignment_required')
                            : null,
                        builder: (field) => InkWell(
                          onTap: _selectSupervisedMentors,
                          borderRadius: BorderRadius.circular(12),
                          child: InputDecorator(
                            decoration: InputDecoration(
                              labelText: tr('admin.users_supervised_mentors'),
                              errorText: field.errorText,
                              prefixIcon: const Icon(Icons.supervisor_account),
                              suffixIcon: const Icon(Icons.chevron_right),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(
                              tr(
                                'admin.users_supervised_mentors_count',
                                namedArgs: {
                                  'count': _selectedMentorIds.length.toString(),
                                },
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    if (isEditing)
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _profileComplete,
                        onChanged: (value) =>
                            setState(() => _profileComplete = value),
                        title: Text(tr('admin.users_profile_complete')),
                      ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _isActive,
                      onChanged: (value) => setState(() => _isActive = value),
                      title: Text(tr('admin.users_active_account')),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _isBanned,
                      onChanged: (value) => setState(() => _isBanned = value),
                      title: Text(tr('admin.users_suspended_account')),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(tr('common.cancel')),
            ),
            FilledButton(
              onPressed: _submit,
              child: Text(
                isEditing ? tr('common.save') : tr('admin.users_create'),
              ),
            ),
          ],
        );
      },
    );
  }

  void _submit() {
    if (_formKey.currentState?.validate() != true) return;
    Navigator.pop(
      context,
      _AdminUserFormResult(
        phoneNumber: _phoneController.text.trim(),
        email: _emailController.text.trim(),
        displayName: _displayNameController.text.trim(),
        firstName: _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim(),
        role: _role,
        supervisedMentorIds: _selectedMentorIds.toList(),
        isBanned: _isBanned,
        isActive: _isActive,
        profileComplete: _profileComplete,
      ),
    );
  }
}

class _AdminUserFormResult {
  const _AdminUserFormResult({
    required this.phoneNumber,
    required this.email,
    required this.displayName,
    required this.firstName,
    required this.lastName,
    required this.role,
    required this.supervisedMentorIds,
    required this.isBanned,
    required this.isActive,
    required this.profileComplete,
  });

  final String phoneNumber;
  final String email;
  final String displayName;
  final String firstName;
  final String lastName;
  final UserRole role;
  final List<String> supervisedMentorIds;
  final bool isBanned;
  final bool isActive;
  final bool profileComplete;
}
