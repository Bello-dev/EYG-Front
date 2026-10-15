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

  AdminUsersQuery get _query => (search: _search, role: _role, status: _status, offlineManaged: _offline, city: _city);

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
      title: suspend ? 'Suspendre ${user.title} ?' : 'Réactiver ${user.title} ?',
      message: suspend ? 'Le compte ne pourra plus se connecter.' : 'Le compte pourra de nouveau se connecter.',
      danger: suspend,
      confirmLabel: suspend ? 'Suspendre' : 'Réactiver',
      icon: Icons.lock_open,
    );
    if (!ok || !mounted) return;
    final token = await hqStepUp(context, ref, title: suspend ? 'Suspendre le compte' : 'Réactiver le compte');
    if (token == null || !mounted) return;
    setState(() => _busyId = user.id);
    try {
      await ref.read(adminRepositoryProvider).updateAdminUser(user.id, isBanned: suspend, isActive: !suspend, stepUpToken: token);
      _refresh();
      if (mounted) showMaquetteToast(context, suspend ? 'Compte suspendu.' : 'Compte réactivé.', icon: Icons.task_alt);
    } catch (e) {
      if (mounted) showMaquetteToast(context, 'Action impossible : $e', icon: Icons.error_outline);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _delete(AdminUserModel user) async {
    final ok = await showNeoConfirm(context, title: 'Supprimer ${user.title} ?', message: 'Cette action est définitive.', danger: true, confirmLabel: 'Supprimer le compte');
    if (!ok || !mounted) return;
    final token = await hqStepUp(context, ref, title: 'Supprimer le compte');
    if (token == null || !mounted) return;
    setState(() => _busyId = user.id);
    try {
      await ref.read(adminRepositoryProvider).deleteAdminUser(user.id, stepUpToken: token);
      _refresh();
      if (mounted) showMaquetteToast(context, 'Compte supprimé.', icon: Icons.delete_outline);
    } catch (e) {
      if (mounted) showMaquetteToast(context, 'Suppression impossible : $e', icon: Icons.error_outline);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(adminUsersProvider(_query));
    final cities = ref.watch(adminUserCitiesProvider).valueOrNull ?? const <String>[];
    final users = async.valueOrNull ?? const <AdminUserModel>[];
    return NeoPageScaffold(
      eyebrow: 'Réseau',
      title: 'Comptes',
      subtitle: async.hasValue ? '${users.length} compte${users.length > 1 ? 's' : ''}' : null,
      navIndex: 2,
      onRefresh: () async => _refresh(),
      actions: [
        NeoIconButton(icon: Icons.cloud_off_outlined, tooltip: 'Apprenantes hors ligne', onTap: () => context.push(RoutePaths.offlineLearners)),
        NeoIconButton(icon: Icons.person_add_alt_1, tooltip: 'Créer un compte', onTap: _edit),
      ],
      children: [
        NeoSearchField(hint: 'Nom, téléphone ou e-mail…', onChanged: (v) => setState(() => _search = v.trim())),
        NeoCard(
          padding: const EdgeInsets.all(10),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: NeoDropdown<UserRole?>(
                      value: _role,
                      items: [null, ...UserRole.values],
                      labelBuilder: (r) => r == null ? 'Tous les rôles' : r.label,
                      onChanged: (v) => setState(() => _role = v),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: NeoDropdown<String?>(
                      value: _city,
                      items: [null, ...cities],
                      labelBuilder: (c) => c ?? 'Toutes les villes',
                      onChanged: (v) => setState(() => _city = v),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              NeoFilterChips<String?>(
                value: _status,
                options: const {null: 'Tous', 'active': 'Actifs', 'suspended': 'Suspendus', 'inactive': 'Inactifs'},
                onChanged: (v) => setState(() => _status = v),
              ),
              const SizedBox(height: 6),
              NeoFilterChips<bool?>(
                value: _offline,
                options: const {null: 'Tous modes', true: 'Hors ligne', false: 'Avec smartphone'},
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
          const NeoEmptyState(icon: Icons.person_search, title: 'Aucun compte', message: 'Aucun compte ne correspond à ces filtres.')
        else
          for (final user in users)
            NeoCard(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      NeoInitials(user.title, color: user.isSuspended ? NeoColors.faint : NeoColors.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(user.title, style: NeoText.strong),
                            Text(
                              [user.phoneNumber, if (user.email.isNotEmpty) user.email, if (user.city.isNotEmpty) user.city].join(' · '),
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
                      NeoStatusPill(label: user.isSuspended ? 'Suspendu' : (user.isActive ? 'Actif' : 'Inactif'), tone: user.isSuspended ? NeoTone.danger : (user.isActive ? NeoTone.success : NeoTone.warning)),
                      if (user.isOfflineManaged) const NeoStatusPill(label: 'Hors ligne', tone: NeoTone.neutral),
                      if (!user.profileComplete) const NeoStatusPill(label: 'Profil incomplet', tone: NeoTone.warning),
                      if (user.supervisedMentorIds.isNotEmpty) NeoStatusPill(label: '${user.supervisedMentorIds.length} mentores suivies', tone: NeoTone.neutral),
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
                        NeoChip(label: 'Modifier', icon: Icons.edit_outlined, compact: true, onTap: () => _edit(user)),
                        NeoChip(
                          label: user.isSuspended ? 'Réactiver' : 'Suspendre',
                          icon: user.isSuspended ? Icons.lock_open : Icons.block,
                          compact: true,
                          alert: !user.isSuspended,
                          onTap: () => _toggleSuspension(user),
                        ),
                        NeoChip(label: 'Supprimer', icon: Icons.delete_outline, compact: true, signal: true, onTap: () => _delete(user)),
                      ],
                    ),
                ],
              ),
            ),
      ],
    );
  }
}
