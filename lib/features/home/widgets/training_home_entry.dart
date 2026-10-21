import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import 'home_neo_styles.dart';

/// Opens the standard course catalogue for roles whose home is supervision.
class TrainingHomeEntry extends StatelessWidget {
  const TrainingHomeEntry({super.key});

  @override
  Widget build(BuildContext context) => NeoCard(
    borderColor: const Color(0xFFBFDBFE),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr('formation_map.my_training'),
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
            color: Color(0xFF1758A6),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          context.tr('formation_map.follow_path'),
          style: const TextStyle(
            fontFamily: 'Outfit',
            fontWeight: FontWeight.w800,
            fontSize: 16,
            height: 1.15,
            color: Color(0xFF0A2540),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          context.tr('formation_map.entry_description'),
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 12,
            height: 1.35,
            color: Color(0xFF5B6A70),
          ),
        ),
        const SizedBox(height: 12),
        LedgeButton(
          expand: true,
          icon: Icons.school_outlined,
          label: context.tr('formation_map.open_training'),
          color: const Color(0xFF1758A6),
          ledge: const Color(0xFF0A3A6E),
          onPressed: () => context.push(RoutePaths.formationMap),
        ),
      ],
    ),
  );
}
