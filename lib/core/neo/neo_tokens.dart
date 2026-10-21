import 'package:flutter/material.dart';

/// Couleurs `:root` de Demo.html.
abstract final class NeoColors {
  static const bg = Color(0xFFF2F5FA);
  static const card = Colors.white;
  static const ink = Color(0xFF0A2540);
  static const muted = Color(0xFF5B6A70);
  static const faint = Color(0xFF94A3B8);
  static const primary = Color(0xFF1758A6);
  static const deep = Color(0xFF073D77);
  static const accent = Color(0xFFEC5B27);
  static const amber = Color(0xFFFFB804);
  static const green = Color(0xFF259F4A);
  static const red = Color(0xFFDC2626);
  static const whatsapp = Color(0xFF25D366);
  static const ledge = Color(0xFFC5D0E0);
  static const ledgeBlue = Color(0xFF0A3A6E);
  static const ledgeGreen = Color(0xFF1A7034);
  static const ledgeOrange = Color(0xFFB23B10);
  static const ledgeAmber = Color(0xFFB88500);
  static const ledgeRed = Color(0xFF991B1B);
  static const edge = Color(0xFFE5EAF2);
  static const soft = Color(0xFFF8FAFC);
  static const blueSoft = Color(0xFFEFF6FF);
  static const blueEdge = Color(0xFFBFDBFE);
  static const greenSoft = Color(0xFFF0FDF4);
  static const greenEdge = Color(0xFFBBF7D0);
  static const orangeSoft = Color(0xFFFFF7ED);
  static const orangeEdge = Color(0xFFFED7AA);
}

abstract final class NeoText {
  static const title = TextStyle(
    fontFamily: 'Outfit',
    fontWeight: FontWeight.w800,
    fontSize: 18,
    height: 1.2,
    color: NeoColors.ink,
  );
  static const heading = TextStyle(
    fontFamily: 'Outfit',
    fontWeight: FontWeight.w800,
    fontSize: 15,
    height: 1.25,
    color: NeoColors.ink,
  );
  static const eyebrow = TextStyle(
    fontFamily: 'Inter',
    fontSize: 10,
    fontWeight: FontWeight.w800,
    letterSpacing: 0.4,
    color: NeoColors.accent,
  );
  static const body = TextStyle(
    fontFamily: 'Inter',
    fontSize: 12,
    height: 1.4,
    color: NeoColors.ink,
  );
  static const muted = TextStyle(
    fontFamily: 'Inter',
    fontSize: 11,
    height: 1.4,
    color: NeoColors.muted,
  );
  static const label = TextStyle(
    fontFamily: 'Inter',
    fontSize: 11,
    fontWeight: FontWeight.w800,
    color: NeoColors.ink,
  );
  static const strong = TextStyle(
    fontFamily: 'Inter',
    fontSize: 12,
    fontWeight: FontWeight.w700,
    color: NeoColors.ink,
  );
}
