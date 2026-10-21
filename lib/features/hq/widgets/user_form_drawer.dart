import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/neo/neo.dart';
import '../../admin/model/admin_models.dart';
import '../../admin/provider/admin_provider.dart';
import '../../auth/model/user_model.dart';
import '../hq_common.dart';

/// Tiroir 3D de création ou de modification d’un compte. `true` si enregistré.
Future<bool> showUserFormDrawer(
  BuildContext context, {
  AdminUserModel? user,
}) async {
  final saved = await showMaquetteDrawer<bool>(
    context,
    builder: (ctx) => _UserFormBody(user: user),
  );
  return saved ?? false;
}

class _UserFormBody extends ConsumerStatefulWidget {
  const _UserFormBody({this.user});

  final AdminUserModel? user;

  @override
  ConsumerState<_UserFormBody> createState() => _UserFormBodyState();
}

class _UserFormBodyState extends ConsumerState<_UserFormBody> {
  late final _displayName = TextEditingController(
    text: widget.user?.displayName ?? '',
  );
  late final _phone = TextEditingController(
    text: widget.user?.phoneNumber ?? '',
  );
  late final _email = TextEditingController(text: widget.user?.email ?? '');
  late final _firstName = TextEditingController(
    text: widget.user?.firstName ?? '',
  );
  late final _lastName = TextEditingController(
    text: widget.user?.lastName ?? '',
  );
  late var _role = widget.user?.role ?? UserRole.mentor;
  late var _profileComplete = widget.user?.profileComplete ?? false;
  late var _active = widget.user?.isActive ?? true;
  late var _banned = widget.user?.isBanned ?? false;
  late Set<String> _mentorIds = {...?widget.user?.supervisedMentorIds};
  List<MentorStatsModel>? _mentors;
  var _mentorQuery = '';
  var _saving = false;
  String? _error;

  bool get _editing => widget.user != null;

  @override
  void initState() {
    super.initState();
    _loadMentors();
  }

  @override
  void dispose() {
    for (final c in [_displayName, _phone, _email, _firstName, _lastName]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadMentors() async {
    try {
      final all = await ref
          .read(adminRepositoryProvider)
          .getMentorsStats(excludeUserId: widget.user?.id);
      if (!mounted) return;
      setState(
        () =>
            _mentors = all.where(_assignable).toList()
              ..sort((a, b) => a.name.compareTo(b.name)),
      );
    } catch (_) {
      if (mounted) setState(() => _mentors = const []);
    }
  }

  bool _assignable(MentorStatsModel mentor) {
    final role = mentor.role.trim().toUpperCase();
    if (role.isNotEmpty && role != 'MENTOR') return false;
    final email = mentor.email.trim().toLowerCase();
    if (email == 'reviewer@test.com' || email == 'review@test.com') {
      return false;
    }
    final selfId = widget.user?.id;
    return selfId == null || selfId.isEmpty || mentor.userId != selfId;
  }

  Future<void> _save() async {
    if (_displayName.text.trim().isEmpty || _phone.text.trim().isEmpty) {
      setState(() => _error = context.tr('admin.users_identity_required'));
      return;
    }
    if (_role == UserRole.sectorChief && _mentorIds.isEmpty) {
      setState(
        () => _error = context.tr('admin.users_mentor_assignment_required'),
      );
      return;
    }
    final token = await hqStepUp(
      context,
      ref,
      title: context.tr(
        _editing ? 'admin.users_edit_title' : 'admin.users_create_title',
      ),
    );
    if (token == null || !mounted) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final repo = ref.read(adminRepositoryProvider);
    final email = _email.text.trim();
    final first = _firstName.text.trim();
    final last = _lastName.text.trim();
    final mentorIds = _role == UserRole.sectorChief
        ? _mentorIds.toList()
        : const <String>[];
    try {
      if (_editing) {
        await repo.updateAdminUser(
          widget.user!.id,
          phoneNumber: _phone.text.trim(),
          email: email,
          displayName: _displayName.text.trim(),
          firstName: first,
          lastName: last,
          role: _role,
          isBanned: _banned,
          isActive: _active,
          profileComplete: _profileComplete,
          supervisedMentorIds: mentorIds,
          stepUpToken: token,
        );
      } else {
        await repo.createAdminUser(
          phoneNumber: _phone.text.trim(),
          displayName: _displayName.text.trim(),
          role: _role,
          email: email.isEmpty ? null : email,
          firstName: first.isEmpty ? null : first,
          lastName: last.isEmpty ? null : last,
          supervisedMentorIds: mentorIds,
          stepUpToken: token,
        );
      }
      if (mounted) {
        Navigator.pop(context, true);
        showMaquetteToast(
          context,
          context.tr(_editing ? 'admin.users_updated' : 'admin.users_created'),
          icon: Icons.task_alt,
        );
      }
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mentors = (_mentors ?? const <MentorStatsModel>[])
        .where(
          (m) =>
              _mentorQuery.isEmpty ||
              '${m.name} ${m.phone ?? ''} ${m.placeLabel}'
                  .toLowerCase()
                  .contains(_mentorQuery.toLowerCase()),
        )
        .toList();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: MaquetteDrawerCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            NeoDrawerHeader(
              eyebrow: context.tr('admin.users_title'),
              eyebrowColor: NeoColors.primary,
              title: _editing
                  ? context.tr(
                      'admin.users_edit_named',
                      namedArgs: {'name': widget.user!.title},
                    )
                  : context.tr('admin.users_create_title'),
            ),
            NeoTextField(
              controller: _displayName,
              label: context.tr('admin.users_display_name'),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: NeoTextField(
                    controller: _firstName,
                    label: context.tr('admin.users_first_name'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: NeoTextField(
                    controller: _lastName,
                    label: context.tr('admin.users_last_name'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            NeoTextField(
              controller: _phone,
              label: context.tr('admin.users_phone'),
              hint: '+237 6…',
              keyboard: TextInputType.phone,
              prefixIcon: Icons.phone_outlined,
            ),
            const SizedBox(height: 10),
            NeoTextField(
              controller: _email,
              label: context.tr('admin.users_email_optional'),
              keyboard: TextInputType.emailAddress,
              prefixIcon: Icons.alternate_email,
            ),
            const SizedBox(height: 10),
            NeoDropdown<UserRole>(
              label: context.tr('admin.users_role'),
              value: _role,
              items: UserRole.values,
              labelBuilder: (r) => r.label,
              onChanged: (v) => setState(() => _role = v ?? _role),
            ),
            if (_role == UserRole.sectorChief) ...[
              const SizedBox(height: 10),
              NeoFieldLabel(
                context.tr(
                  'admin.users_supervised_mentors_count',
                  namedArgs: {'count': '${_mentorIds.length}'},
                ),
              ),
              if (_mentors == null)
                const LinearProgressIndicator(minHeight: 3)
              else ...[
                NeoSearchField(
                  hint: context.tr('admin.users_search_mentor'),
                  onChanged: (v) => setState(() => _mentorQuery = v.trim()),
                ),
                const SizedBox(height: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 240),
                  child: mentors.isEmpty
                      ? Text(
                          context.tr('admin.users_no_mentor_available'),
                          style: NeoText.muted,
                        )
                      : ListView(
                          shrinkWrap: true,
                          children: [
                            for (final mentor in mentors)
                              NeoCheckTile(
                                label: mentor.name,
                                subtitle: [
                                  if ((mentor.phone ?? '').isNotEmpty)
                                    mentor.phone!,
                                  if (mentor.placeLabel.isNotEmpty)
                                    mentor.placeLabel,
                                ].join(' · '),
                                value: _mentorIds.contains(mentor.mentorId),
                                onChanged: (v) => setState(
                                  () => _mentorIds = {..._mentorIds}
                                    ..removeWhere((id) => id == mentor.mentorId)
                                    ..addAll([if (v) mentor.mentorId]),
                                ),
                              ),
                          ],
                        ),
                ),
              ],
            ],
            if (_editing) ...[
              const SizedBox(height: 8),
              NeoSwitchRow(
                label: context.tr('admin.users_profile_complete'),
                value: _profileComplete,
                onChanged: (v) => setState(() => _profileComplete = v),
              ),
              NeoSwitchRow(
                label: context.tr('admin.users_active_account'),
                value: _active,
                onChanged: (v) => setState(() => _active = v),
              ),
              NeoSwitchRow(
                label: context.tr('admin.users_suspended_account'),
                value: _banned,
                onChanged: (v) => setState(() => _banned = v),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 10),
              NeoStatusPill(label: _error!, tone: NeoTone.danger),
            ],
            const SizedBox(height: 14),
            LedgeButton(
              expand: true,
              icon: _editing ? Icons.save_outlined : Icons.person_add_alt_1,
              label: _saving
                  ? '…'
                  : context.tr(
                      _editing ? 'common.save' : 'admin.users_create_title',
                    ),
              color: NeoColors.primary,
              ledge: NeoColors.ledgeBlue,
              onPressed: _saving ? () {} : _save,
            ),
          ],
        ),
      ),
    );
  }
}
