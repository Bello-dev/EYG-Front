import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/di/current_user_provider.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/router/app_router.dart';
import '../providers/home_provider.dart';
import 'home_neo_styles.dart';
import 'maquette_layout.dart';

/// Mentorée — onglet Devenir Mentore (maquette page 3).
class BecomeMentorHome extends ConsumerStatefulWidget {
  const BecomeMentorHome({super.key, required this.courseId, required this.completed, required this.total});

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
      final response = await ref.read(apiClientProvider).get(ApiEndpoints.v2Home);
      final refMap = response.data['referent_mentor'] ?? response.data['referentMentor'];
      if (refMap is Map && mounted) {
        setState(() => _referent = Map<String, dynamic>.from(refMap));
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final certified = ref.watch(homeDashboardProvider).mentorStatus?.isCertified == true;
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
              const NeoChip(label: 'Transmission', compact: true),
              const SizedBox(height: 8),
              const Text(
                'Devenir Mentore à votre tour',
                style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w800, fontSize: 16, height: 1.15, color: Color(0xFF1758A6)),
              ),
              const SizedBox(height: 12),
              _step(
                widget.total > 0
                    ? '1. Compléter les ${widget.total} modules certifiants'
                    : '1. Compléter les modules certifiants',
                widget.total == 0 ? 'Modules à ouvrir' : 'Module ${widget.completed.clamp(0, widget.total)}/${widget.total}',
                locked: false,
              ),
              const SizedBox(height: 8),
              _step('2. Réussir l\'examen final (score ≥ 80%)', certified ? 'Validé' : (examOpen ? 'À passer' : 'Verrouillé'), locked: !examOpen),
              const SizedBox(height: 8),
              _step('3. Recevoir sa première cohorte', certified ? 'Débloqué' : 'Verrouillé', locked: !certified),
              const SizedBox(height: 12),
              Opacity(
                opacity: toolsUnlocked ? 1 : 0.55,
                child: LedgeButton(
                  expand: true,
                  color: toolsUnlocked ? const Color(0xFF1758A6) : const Color(0xFF94A3B8),
                  ledge: toolsUnlocked ? const Color(0xFF0A3A6E) : const Color(0xFF64748B),
                  icon: toolsUnlocked ? Icons.lock_open : Icons.lock,
                  label: toolsUnlocked ? 'OUVRIR MES OUTILS DE MENTORE' : 'Débloquer mes outils de Mentore (Verrouillé)',
                  onPressed: toolsUnlocked
                      ? () => context.push(RoutePaths.home)
                      : (widget.courseId != null ? () => context.push(RoutePaths.courseDetailPath(widget.courseId!)) : () {}),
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
              const Text(
                'Votre Mentore Référente actuelle',
                style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w700, fontSize: 14, color: Color(0xFF0A2540)),
              ),
              const SizedBox(height: 4),
              const Text(
                'Un conseil ou un point bloquant ? Échangez directement avec votre référente :',
                style: TextStyle(fontFamily: 'Inter', fontSize: 11, height: 1.35, color: Color(0xFF5B6A70)),
              ),
              const SizedBox(height: 10),
              _ReferentBlock(referent: _referent, city: ref.watch(currentUserProvider).valueOrNull?.city ?? ''),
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
    final name = (referent?['name'] ?? referent?['display_name'] ?? referent?['displayName'])?.toString().trim() ?? '';
    final role = (referent?['title'] ?? referent?['role_label'] ?? 'Mentore référente').toString();
    final phone = _digits(referent?['phone'] ?? referent?['phone_number']);

    if (name.isEmpty && phone.isEmpty) {
      return Text(
        city.isEmpty
            ? 'Votre référente sera affichée dès qu’elle est assignée dans le réseau.'
            : 'Référente du secteur $city — contactez votre chef de secteur via l’équipe Omundu si besoin.',
        style: const TextStyle(fontFamily: 'Inter', fontSize: 12, color: Color(0xFF5B6A70)),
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
                Text(name.isEmpty ? 'Mentore référente' : name, style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w700, fontSize: 12, color: Color(0xFF0A2540))),
                Text(role, style: const TextStyle(fontFamily: 'Inter', fontSize: 10, color: Color(0xFF5B6A70))),
              ],
            ),
          ),
          if (phone.isNotEmpty)
            WhatsAppButton(
              compact: true,
              onPressed: () => launchUrl(Uri.parse('https://wa.me/$phone'), mode: LaunchMode.externalApplication),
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

Widget _step(String title, String state, {required bool locked}) {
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
          Text(state, style: const TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF1758A6))),
      ],
    ),
  );
}
