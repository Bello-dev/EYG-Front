import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/current_user_provider.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/whatsapp_contact.dart';
import '../providers/home_provider.dart';
import 'home_neo_styles.dart';
import 'maquette_layout.dart';

/// Mentorée — onglet Devenir Mentore (maquette page 3).
class BecomeMentorHome extends ConsumerStatefulWidget {
  const BecomeMentorHome({
    super.key,
    required this.courseId,
    required this.completed,
    required this.total,
  });

  final String? courseId;
  final int completed;
  final int total;

  @override
  ConsumerState<BecomeMentorHome> createState() => _BecomeMentorHomeState();
}

class _BecomeMentorHomeState extends ConsumerState<BecomeMentorHome> {
  Map<String, dynamic>? _referent;

  @override
  void initState() {
    super.initState();
    _loadReferent();
  }

  Future<void> _loadReferent() async {
    try {
      final response = await ref
          .read(apiClientProvider)
          .get(ApiEndpoints.v2Home);
      final refMap =
          response.data['referent_mentor'] ?? response.data['referentMentor'];
      if (refMap is Map && mounted) {
        setState(() => _referent = Map<String, dynamic>.from(refMap));
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final certified =
        ref.watch(homeDashboardProvider).mentorStatus?.isCertified == true;
    final modulesDone = widget.total > 0 && widget.completed >= widget.total;
    final examOpen = certified || modulesDone;
    final toolsUnlocked = certified;

    return ListView(
      padding: MaquetteLayout.scrollPaddingFor(context),
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        NeoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NeoChip(
                label: context.tr('formation_map.transmission'),
                compact: true,
              ),
              const SizedBox(height: 8),
              Text(
                context.tr('formation_map.become_mentor'),
                style: const TextStyle(
                  fontFamily: 'Outfit',
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  height: 1.15,
                  color: Color(0xFF1758A6),
                ),
              ),
              const SizedBox(height: 12),
              _step(
                widget.total > 0
                    ? context.tr(
                        'formation_map.complete_modules_count',
                        namedArgs: {'total': '${widget.total}'},
                      )
                    : context.tr('formation_map.complete_modules'),
                widget.total == 0
                    ? context.tr('formation_map.modules_to_open')
                    : context.tr(
                        'formation_map.module_progress',
                        namedArgs: {
                          'completed':
                              '${widget.completed.clamp(0, widget.total)}',
                          'total': '${widget.total}',
                        },
                      ),
                locked: false,
              ),
              const SizedBox(height: 8),
              _step(
                context.tr('formation_map.pass_final_exam'),
                certified
                    ? context.tr('formation_map.validated')
                    : examOpen
                    ? context.tr('formation_map.to_take')
                    : context.tr('formation_map.locked'),
                locked: !examOpen,
              ),
              const SizedBox(height: 8),
              _step(
                context.tr('formation_map.receive_cohort'),
                certified
                    ? context.tr('formation_map.unlocked')
                    : context.tr('formation_map.locked'),
                locked: !certified,
              ),
              const SizedBox(height: 12),
              Opacity(
                opacity: toolsUnlocked ? 1 : 0.55,
                child: LedgeButton(
                  expand: true,
                  color: toolsUnlocked
                      ? const Color(0xFF1758A6)
                      : const Color(0xFF94A3B8),
                  ledge: toolsUnlocked
                      ? const Color(0xFF0A3A6E)
                      : const Color(0xFF64748B),
                  icon: toolsUnlocked ? Icons.lock_open : Icons.lock,
                  label: toolsUnlocked
                      ? context.tr('formation_map.open_mentor_tools')
                      : context.tr('formation_map.unlock_mentor_tools'),
                  onPressed: toolsUnlocked
                      ? () => context.push(RoutePaths.home)
                      : (widget.courseId != null
                            ? () => context.push(
                                RoutePaths.courseDetailPath(widget.courseId!),
                              )
                            : () {}),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        NeoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('formation_map.current_referent'),
                style: const TextStyle(
                  fontFamily: 'Outfit',
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: Color(0xFF0A2540),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                context.tr('formation_map.referent_help'),
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11,
                  height: 1.35,
                  color: Color(0xFF5B6A70),
                ),
              ),
              const SizedBox(height: 10),
              _ReferentBlock(
                referent: _referent,
                city: ref.watch(currentUserProvider).valueOrNull?.city ?? '',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ReferentBlock extends StatelessWidget {
  const _ReferentBlock({required this.referent, required this.city});

  final Map<String, dynamic>? referent;
  final String city;

  @override
  Widget build(BuildContext context) {
    final name =
        (referent?['name'] ??
                referent?['display_name'] ??
                referent?['displayName'])
            ?.toString()
            .trim() ??
        '';
    final role =
        (referent?['title'] ??
                referent?['role_label'] ??
                context.tr('formation_map.referent_role'))
            .toString();
    final phone = _digits(referent?['phone'] ?? referent?['phone_number']);

    if (name.isEmpty && phone.isEmpty) {
      return Text(
        city.isEmpty
            ? context.tr('formation_map.referent_pending')
            : context.tr(
                'formation_map.referent_sector',
                namedArgs: {'city': city},
              ),
        style: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 12,
          color: Color(0xFF5B6A70),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5EAF2)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name.isEmpty
                      ? context.tr('formation_map.referent_role')
                      : name,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    color: Color(0xFF0A2540),
                  ),
                ),
                Text(
                  role,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    color: Color(0xFF5B6A70),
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
                name: name,
                topic: 'training',
              ),
            ),
        ],
      ),
    );
  }
}

String _digits(Object? raw) {
  if (raw == null) return '';
  return raw.toString().replaceAll(RegExp('[^0-9]'), '');
}

Widget _step(String title, String state, {required bool locked}) => Container(
  padding: const EdgeInsets.all(10),
  decoration: BoxDecoration(
    color: const Color(0xFFF8FAFC),
    borderRadius: BorderRadius.circular(12),
    border: Border.all(color: const Color(0xFFE5EAF2)),
  ),
  child: Row(
    children: [
      Expanded(
        child: Text(
          title,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: locked ? const Color(0xFF94A3B8) : const Color(0xFF0A2540),
          ),
        ),
      ),
      const SizedBox(width: 8),
      if (locked)
        const Icon(Icons.lock, size: 16, color: Color(0xFF94A3B8))
      else
        Text(
          state,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: Color(0xFF1758A6),
          ),
        ),
    ],
  ),
);
