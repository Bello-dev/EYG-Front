import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/neo/neo_form.dart';
import '../../../core/neo/neo_page.dart';
import '../../../core/neo/neo_tokens.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/whatsapp_contact.dart';
import '../../mentees/model/mentee_model.dart';
import '../../mentorship/providers/mentorship_provider.dart';
import 'home_neo_styles.dart';
import 'maquette_layout.dart';
import 'maquette_role_drawers.dart';

enum _MenteeFilter { all, enrolled, atRisk, offline }

/// Mentore certifiée — onglet Bénéficiaires (maquette page 6).
class MentorMenteesHome extends ConsumerStatefulWidget {
  const MentorMenteesHome({super.key, this.refreshToken = 0});

  final int refreshToken;

  @override
  ConsumerState<MentorMenteesHome> createState() => _MentorMenteesHomeState();
}

class _MentorMenteesHomeState extends ConsumerState<MentorMenteesHome> {
  var _filter = _MenteeFilter.all;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(mentorshipProvider.notifier).loadMentees());
  }

  @override
  void didUpdateWidget(covariant MentorMenteesHome oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) {
      ref.read(mentorshipProvider.notifier).loadMentees();
    }
  }

  Future<void> _openAddMentee() async {
    await showMaquetteAddMenteeDrawer(
      context,
      ref,
      onAdded: () => ref.read(mentorshipProvider.notifier).loadMentees(),
    );
  }

  bool _matches(MenteeModel m) => switch (_filter) {
    _MenteeFilter.all => true,
    _MenteeFilter.enrolled => m.schoolStatus == SchoolStatus.enrolled,
    _MenteeFilter.atRisk =>
      m.schoolStatus == SchoolStatus.dropoutRisk ||
          m.schoolStatus == SchoolStatus.droppedOut,
    _MenteeFilter.offline => m.isOfflineManaged,
  };

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(mentorshipProvider);
    final own = state.mentees.where((m) => m.isOwn).toList();
    final mentees =
        state.filteredMentees.where((m) => m.isOwn && _matches(m)).toList()
          ..sort((a, b) => a.fullName.compareTo(b.fullName));
    final atRiskCount = own
        .where(
          (m) =>
              m.schoolStatus == SchoolStatus.dropoutRisk ||
              m.schoolStatus == SchoolStatus.droppedOut,
        )
        .length;
    final offlineCount = own.where((m) => m.isOfflineManaged).length;

    return RefreshIndicator(
      onRefresh: () => ref.read(mentorshipProvider.notifier).loadMentees(),
      child: ListView(
        padding: MaquetteLayout.scrollPaddingFor(context),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          NeoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr(
                              'home.followed_mentees_count',
                              namedArgs: {'count': '${own.length}'},
                            ),
                            style: const TextStyle(
                              fontFamily: 'Outfit',
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                              height: 1.15,
                              color: Color(0xFF0A2540),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            context.tr('home.mentees_intro'),
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 11,
                              color: Color(0xFF5B6A70),
                            ),
                          ),
                        ],
                      ),
                    ),
                    LedgeButton(
                      compact: true,
                      label: context.tr('home.add_mentee_short'),
                      onPressed: _openAddMentee,
                    ),
                  ],
                ),
                if (own.length > 3) ...[
                  const SizedBox(height: 10),
                  NeoSearchField(
                    hint: context.tr('home.mentee_search'),
                    initial: state.searchQuery,
                    onChanged: ref
                        .read(mentorshipProvider.notifier)
                        .setSearchQuery,
                  ),
                ],
                if (own.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  NeoFilterChips<_MenteeFilter>(
                    value: _filter,
                    options: {
                      _MenteeFilter.all: context.tr('admin.mentees_filter_all'),
                      _MenteeFilter.enrolled: context.tr(
                        'home.filter_enrolled',
                      ),
                      _MenteeFilter.atRisk: context.tr(
                        'home.filter_at_risk',
                        namedArgs: {'count': '$atRiskCount'},
                      ),
                      if (offlineCount > 0)
                        _MenteeFilter.offline: context.tr(
                          'home.filter_offline',
                          namedArgs: {'count': '$offlineCount'},
                        ),
                    },
                    onChanged: (v) => setState(() => _filter = v),
                  ),
                ],
                const SizedBox(height: 8),
                if (state.isLoading && own.isEmpty)
                  const NeoLoadingState()
                else if (state.errorMessage != null && own.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      state.errorMessage!,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        color: Color(0xFF5B6A70),
                      ),
                    ),
                  )
                else if (own.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      context.tr('home.no_registered_mentee'),
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        color: Color(0xFF5B6A70),
                      ),
                    ),
                  )
                else if (mentees.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      context.tr('home.no_mentee_search_match'),
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        color: Color(0xFF5B6A70),
                      ),
                    ),
                  )
                else
                  for (var i = 0; i < mentees.length; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    _MenteeRosterRow(mentee: mentees[i]),
                  ],
              ],
            ),
          ),
          const SizedBox(height: MaquetteLayout.sectionGap),
          NeoCard(
            child: NeoListRow(
              showDivider: false,
              leading: const Icon(
                Icons.cloud_off_outlined,
                size: 22,
                color: Color(0xFF1758A6),
              ),
              title: 'Apprenantes hors ligne',
              subtitle:
                  'Filles sans smartphone : comptes, modules et examen suivis par vous',
              onTap: () => context.push(RoutePaths.offlineLearners),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenteeRosterRow extends StatelessWidget {
  const _MenteeRosterRow({required this.mentee});

  final MenteeModel mentee;

  @override
  Widget build(BuildContext context) {
    final atRisk =
        mentee.schoolStatus == SchoolStatus.dropoutRisk ||
        mentee.schoolStatus == SchoolStatus.droppedOut;
    final (bg, border) = atRisk
        ? (
            const Color(0xFFFFF7ED).withValues(alpha: 0.6),
            const Color(0xFFFFEDD5),
          )
        : (const Color(0xFFF8FAFC), const Color(0xFFE5EAF2));

    final agePart = mentee.age != null ? ' (${mentee.age} ans)' : '';
    final school = (mentee.schoolName ?? '').trim();
    final subtitle = atRisk
        ? _riskSubtitle(mentee)
        : [
            if (school.isNotEmpty) school,
            mentee.schoolStatus.label,
          ].where((s) => s.isNotEmpty).join(' · ');

    final phone = _phoneDigits(mentee.phone);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => context.push(RoutePaths.menteeDetailPath(mentee.id)),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border),
        ),
        child: Row(
          children: [
            NeoInitials(
              mentee.fullName,
              photoUrl: mentee.photoUrl,
              size: 32,
              color: atRisk ? NeoColors.accent : NeoColors.primary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${mentee.fullName}$agePart',
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                      color: Color(0xFF0A2540),
                    ),
                  ),
                  if (subtitle.isNotEmpty)
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 10,
                        fontWeight: atRisk ? FontWeight.w600 : FontWeight.w500,
                        color: atRisk
                            ? const Color(0xFFEC5B27)
                            : const Color(0xFF5B6A70),
                      ),
                    ),
                ],
              ),
            ),
            if (phone.isNotEmpty)
              WhatsAppButton(
                compact: true,
                onPressed: () => openWhatsAppDraft(
                  context,
                  phone: phone,
                  name: mentee.fullName,
                  topic: 'mentee',
                ),
              ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right, size: 18, color: Color(0xFF94A3B8)),
          ],
        ),
      ),
    );
  }

  String _riskSubtitle(MenteeModel mentee) {
    final notes = (mentee.notes ?? '').trim();
    if (notes.isNotEmpty) return notes;
    return mentee.schoolStatus.label;
  }
}

String _phoneDigits(String? phone) {
  if (phone == null) return '';
  return phone.replaceAll(RegExp('[^0-9]'), '');
}
