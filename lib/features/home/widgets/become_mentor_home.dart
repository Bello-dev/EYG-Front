import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../providers/home_provider.dart';
import 'home_neo_styles.dart';

class BecomeMentorHome extends ConsumerWidget {
  const BecomeMentorHome({super.key, required this.courseId, required this.completed, required this.total});

  final String? courseId;
  final int completed;
  final int total;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final certified = ref.watch(homeDashboardProvider).mentorStatus?.isCertified == true;
    final modulesDone = total > 0 && completed >= total;
    final examOpen = certified || modulesDone;
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
      children: [
        DemoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'DEVENIR MENTORE',
                style: TextStyle(fontFamily: 'Inter', fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 0.6, color: Color(0xFF1758A6)),
              ),
              const SizedBox(height: 4),
              const Text(
                'Devenir Mentore à votre tour',
                style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w800, fontSize: 16, color: Color(0xFF1758A6)),
              ),
              const SizedBox(height: 8),
              const Text(
                "Le programme prépare les mentorées à accompagner à leur tour d'autres jeunes, une fois la certification obtenue.",
                style: TextStyle(fontFamily: 'Inter', fontSize: 12, height: 1.4, color: Color(0xFF5B6A70)),
              ),
              const SizedBox(height: 12),
              _step('1. Compléter les modules certifiants', total == 0 ? 'Cours à ouvrir' : '$completed sur $total', locked: false),
              const SizedBox(height: 8),
              _step('2. Réussir l\'examen final', certified ? 'Validé' : (examOpen ? 'À passer' : 'Verrouillé'), locked: !examOpen),
              const SizedBox(height: 8),
              _step('3. Recevoir sa première cohorte', certified ? 'Débloqué' : 'Verrouillé', locked: !certified),
              if (courseId != null && !certified) ...[
                const SizedBox(height: 12),
                LedgeButton(
                  expand: true,
                  color: const Color(0xFF1758A6),
                  ledge: const Color(0xFF0A3A6E),
                  label: modulesDone ? 'OUVRIR L\'EXAMEN' : 'CONTINUER LA FORMATION',
                  onPressed: () => context.push(RoutePaths.courseDetailPath(courseId!)),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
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
        Expanded(child: Text(title, style: TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.w700, color: locked ? const Color(0xFF94A3B8) : const Color(0xFF0A2540)))),
        const SizedBox(width: 8),
        if (locked) const Icon(Icons.lock, size: 16, color: Color(0xFF94A3B8)) else Text(state, style: const TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF1758A6))),
      ],
    ),
  );
}
