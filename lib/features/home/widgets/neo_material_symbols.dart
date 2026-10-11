import 'package:flutter/material.dart';
import 'package:material_symbols_icons/material_symbols_icons.dart';

/// Icônes Material Symbols (fill) pour l’UI neo admin / accueil.
class NeoMaterialSymbol extends StatelessWidget {
  const NeoMaterialSymbol(this.name, {super.key, required this.color, this.size = 18});

  final String name;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Icon(
      _icon(name),
      size: size,
      color: color,
      fill: 1.0,
      weight: 600,
      grade: 0,
      opticalSize: size,
    );
  }

  static IconData _icon(String name) => switch (name) {
        'verified' => Symbols.verified,
        'groups' => Symbols.groups,
        'schedule' => Symbols.schedule,
        'local_fire_department' => Symbols.local_fire_department,
        'crisis_alert' => Symbols.crisis_alert,
        'health_and_safety' => Symbols.health_and_safety,
        'insights' => Symbols.insights,
        'event' => Symbols.event,
        'person_pin' => Symbols.person_pin,
        'diversity_3' => Symbols.diversity_3,
        _ => Symbols.analytics,
      };
}
