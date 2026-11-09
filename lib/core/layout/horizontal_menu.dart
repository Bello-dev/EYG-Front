import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';

/// Category menus stay on one line; labels keep their natural width.
class HorizontalMenuBar extends StatelessWidget {
  const HorizontalMenuBar({
    super.key,
    required this.children,
    this.spacing = 8,
  });

  final List<Widget> children;
  final double spacing;

  @override
  Widget build(BuildContext context) => ScrollConfiguration(
    behavior: ScrollConfiguration.of(context).copyWith(
      dragDevices: {
        ...ScrollConfiguration.of(context).dragDevices,
        PointerDeviceKind.mouse,
      },
    ),
    child: SingleChildScrollView(
      primary: false,
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) SizedBox(width: spacing),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: children[i],
            ),
          ],
        ],
      ),
    ),
  );
}
