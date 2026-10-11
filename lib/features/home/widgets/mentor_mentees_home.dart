import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../mentees/model/mentee_model.dart';
import '../../mentees/widgets/new_mentee_modal.dart';
import '../../mentorship/providers/mentorship_provider.dart';
import 'home_neo_styles.dart';
import 'maquette_layout.dart';

/// Mentore certifiée — onglet Bénéficiaires (maquette page 6).
class MentorMenteesHome extends ConsumerStatefulWidget {
  const MentorMenteesHome({super.key, this.refreshToken = 0});

  final int refreshToken;

  @override
  ConsumerState<MentorMenteesHome> createState() => _MentorMenteesHomeState();
}

class _MentorMenteesHomeState extends ConsumerState<MentorMenteesHome> {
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
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const NewMenteeModal(),
    );
    if (mounted) await ref.read(mentorshipProvider.notifier).loadMentees();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(mentorshipProvider);
    final mentees = state.mentees.where((m) => m.isOwn).toList()
      ..sort((a, b) => a.fullName.compareTo(b.fullName));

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
                            'Bénéficiaires Suivis (${mentees.length})',
                            style: const TextStyle(
                              fontFamily: 'Outfit',
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                              height: 1.15,
                              color: Color(0xFF0A2540),
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Jeunes sous votre mentorat bienveillant',
                            style: TextStyle(fontFamily: 'Inter', fontSize: 11, color: Color(0xFF5B6A70)),
                          ),
                        ],
                      ),
                    ),
                    LedgeButton(
                      compact: true,
                      label: '+ Ajouter',
                      onPressed: _openAddMentee,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                if (state.isLoading && mentees.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (state.errorMessage != null && mentees.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      state.errorMessage!,
                      style: const TextStyle(fontFamily: 'Inter', fontSize: 12, color: Color(0xFF5B6A70)),
                    ),
                  )
                else if (mentees.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      'Aucune bénéficiaire enregistrée.',
                      style: TextStyle(fontFamily: 'Inter', fontSize: 12, color: Color(0xFF5B6A70)),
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
    final atRisk = mentee.schoolStatus == SchoolStatus.dropoutRisk || mentee.schoolStatus == SchoolStatus.droppedOut;
    final (bg, border) = atRisk
        ? (const Color(0xFFFFF7ED).withValues(alpha: 0.6), const Color(0xFFFFEDD5))
        : (const Color(0xFFF8FAFC), const Color(0xFFE5EAF2));

    final agePart = mentee.age != null ? ' (${mentee.age} ans)' : '';
    final school = (mentee.schoolName ?? '').trim();
    final subtitle = atRisk
        ? _riskSubtitle(mentee)
        : [if (school.isNotEmpty) school, mentee.schoolStatus.label].where((s) => s.isNotEmpty).join(' · ');

    final phone = _phoneDigits(mentee.phone);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${mentee.fullName}$agePart',
                  style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w700, fontSize: 12, color: Color(0xFF0A2540)),
                ),
                if (subtitle.isNotEmpty)
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 10,
                      fontWeight: atRisk ? FontWeight.w600 : FontWeight.w500,
                      color: atRisk ? const Color(0xFFEC5B27) : const Color(0xFF5B6A70),
                    ),
                  ),
              ],
            ),
          ),
          if (phone.isNotEmpty)
            WhatsAppButton(
              compact: true,
              onPressed: () => launchUrl(
                Uri.parse('https://wa.me/$phone'),
                mode: LaunchMode.externalApplication,
              ),
            ),
        ],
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
