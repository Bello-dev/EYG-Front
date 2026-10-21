import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import 'neo_tokens.dart';

/// Contour arrondi avec rebord plein décalé vers le bas (ombre « ledge » sans flou).
/// Utilisable partout où Flutter attend une `ShapeBorder` : boutons, cartes, popups, onglets.
class NeoLedgeBorder extends OutlinedBorder {
  const NeoLedgeBorder({
    super.side = BorderSide.none,
    this.borderRadius = const BorderRadius.all(Radius.circular(12)),
    this.ledgeColor = NeoColors.ledge,
    this.depth = 4,
  });

  final BorderRadiusGeometry borderRadius;
  final Color ledgeColor;
  final double depth;

  RRect _rrect(Rect rect, TextDirection? textDirection) =>
      borderRadius.resolve(textDirection).toRRect(rect);

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(side.strokeInset);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRRect(_rrect(rect, textDirection).deflate(side.strokeInset));

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRRect(_rrect(rect, textDirection));

  @override
  void paintInterior(
    Canvas canvas,
    Rect rect,
    Paint paint, {
    TextDirection? textDirection,
  }) {
    canvas.drawRRect(_rrect(rect, textDirection), paint);
  }

  @override
  bool get preferPaintInterior => true;

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final body = _rrect(rect, textDirection);
    if (depth > 0 && ledgeColor.a > 0) {
      final ledge = Path.combine(
        PathOperation.difference,
        Path()..addRRect(body.shift(Offset(0, depth))),
        Path()..addRRect(body),
      );
      canvas.drawPath(ledge, Paint()..color = ledgeColor);
    }
    if (side.style != BorderStyle.none && side.width > 0) {
      canvas.drawRRect(body.deflate(side.width / 2), side.toPaint());
    }
  }

  @override
  NeoLedgeBorder copyWith({
    BorderSide? side,
    BorderRadiusGeometry? borderRadius,
    Color? ledgeColor,
    double? depth,
  }) => NeoLedgeBorder(
    side: side ?? this.side,
    borderRadius: borderRadius ?? this.borderRadius,
    ledgeColor: ledgeColor ?? this.ledgeColor,
    depth: depth ?? this.depth,
  );

  @override
  ShapeBorder scale(double t) => NeoLedgeBorder(
    side: side.scale(t),
    borderRadius: borderRadius * t,
    ledgeColor: ledgeColor,
    depth: depth * t,
  );

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) {
    if (a is NeoLedgeBorder) {
      return NeoLedgeBorder(
        side: BorderSide.lerp(a.side, side, t),
        borderRadius: BorderRadiusGeometry.lerp(
          a.borderRadius,
          borderRadius,
          t,
        )!,
        ledgeColor: Color.lerp(a.ledgeColor, ledgeColor, t)!,
        depth: lerpDouble(a.depth, depth, t)!,
      );
    }
    return super.lerpFrom(a, t);
  }

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) {
    if (b is NeoLedgeBorder) return b.lerpFrom(this, t);
    return super.lerpTo(b, t);
  }

  @override
  bool operator ==(Object other) =>
      other is NeoLedgeBorder &&
      other.side == side &&
      other.borderRadius == borderRadius &&
      other.ledgeColor == ledgeColor &&
      other.depth == depth;

  @override
  int get hashCode => Object.hash(side, borderRadius, ledgeColor, depth);
}

/// Bordure de champ 2px avec rebord plein sous le champ (`input` de la maquette).
class NeoInputBorder extends OutlineInputBorder {
  const NeoInputBorder({
    super.borderSide = const BorderSide(color: NeoColors.edge, width: 2),
    super.borderRadius = const BorderRadius.all(Radius.circular(12)),
    this.ledgeColor = NeoColors.ledge,
    this.depth = 3,
  });

  final Color ledgeColor;
  final double depth;

  @override
  NeoInputBorder copyWith({
    BorderSide? borderSide,
    BorderRadius? borderRadius,
    double? gapPadding,
    Color? ledgeColor,
    double? depth,
  }) => NeoInputBorder(
    borderSide: borderSide ?? this.borderSide,
    borderRadius: borderRadius ?? this.borderRadius,
    ledgeColor: ledgeColor ?? this.ledgeColor,
    depth: depth ?? this.depth,
  );

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    double? gapStart,
    double gapExtent = 0.0,
    double gapPercentage = 0.0,
    TextDirection? textDirection,
  }) {
    if (depth > 0) {
      final body = borderRadius.toRRect(rect);
      final ledge = Path.combine(
        PathOperation.difference,
        Path()..addRRect(body.shift(Offset(0, depth))),
        Path()..addRRect(body),
      );
      canvas.drawPath(ledge, Paint()..color = ledgeColor);
    }
    super.paint(
      canvas,
      rect,
      gapStart: gapStart,
      gapExtent: gapExtent,
      gapPercentage: gapPercentage,
      textDirection: textDirection,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is NeoInputBorder &&
      super == other &&
      other.ledgeColor == ledgeColor &&
      other.depth == depth;

  @override
  int get hashCode => Object.hash(super.hashCode, ledgeColor, depth);
}
