import 'package:flutter/material.dart';

import 'maquette_layout.dart';

/// Liste scrollable standard (#main-content maquette).
class MaquetteScrollScreen extends StatelessWidget {
  const MaquetteScrollScreen({
    super.key,
    required this.children,
    this.padding,
    this.controller,
    this.physics = const AlwaysScrollableScrollPhysics(),
  });

  final List<Widget> children;
  final EdgeInsets? padding;
  final ScrollController? controller;
  final ScrollPhysics physics;

  @override
  Widget build(BuildContext context) {
    return ListView(
      controller: controller,
      physics: physics,
      padding: padding ?? MaquetteLayout.scrollPaddingFor(context),
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(height: MaquetteLayout.sectionGap),
          SizedBox(width: double.infinity, child: children[i]),
        ],
      ],
    );
  }
}

/// Colonne d’écran d’accueil (onglet 0) avec gaps maquette.
class MaquetteRoleColumn extends StatelessWidget {
  const MaquetteRoleColumn({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(height: MaquetteLayout.sectionGap),
          children[i],
        ],
      ],
    );
  }
}
