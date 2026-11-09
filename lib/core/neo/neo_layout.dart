import 'package:flutter/material.dart';

/// Mesures extraites de Demo.html (Tailwind + CSS neo).
abstract final class MaquetteLayout {
  static const shellMaxWidth = 448.0;
  static const shellBackground = Color(0xFFF2F5FA);

  /// `px-3.5` sur `#main-content`
  static const contentPaddingH = 14.0;

  /// `pt-3`
  static const contentPaddingTop = 12.0;

  /// `gap-3.5` / `.role-screen { gap: 14px }`
  static const sectionGap = 14.0;

  /// `pb-24` (réserve nav)
  static const contentPaddingBottom = 96.0;

  /// Top bar : `px-3.5 py-2.5`
  static const topBarPadding = EdgeInsets.fromLTRB(14, 10, 14, 10);

  /// Avatar maquette `w-8 h-8`
  static const avatarSize = 32.0;

  /// `.duo-world-map { gap: 24px }`
  static const mapModuleGap = 24.0;

  /// `#main-content` : `px-3.5 pt-3 pb-24`
  static const scrollPadding = EdgeInsets.fromLTRB(
    contentPaddingH,
    contentPaddingTop,
    contentPaddingH,
    contentPaddingBottom,
  );

  /// Interior gutters grow modestly, without constraining the page itself.
  static double horizontalFor(double width) {
    if (width < 360) return 12;
    if (width < 600) return contentPaddingH;
    if (width < 1200) return 24;
    return 32;
  }

  static EdgeInsets scrollPaddingFor(BuildContext context) {
    final h = horizontalFor(MediaQuery.sizeOf(context).width);
    return EdgeInsets.fromLTRB(h, contentPaddingTop, h, contentPaddingBottom);
  }

  static EdgeInsets homeContentPaddingFor(BuildContext context) {
    final h = horizontalFor(MediaQuery.sizeOf(context).width);
    return EdgeInsets.symmetric(horizontal: h);
  }

  /// `.day-neo` : clamp(22px, 6.2vw, 27px)
  static double neoDayDiameter(double width) {
    if (width <= 360) return 22;
    if (width >= 430) return 27;
    return 22 + (width - 360) / 70 * 5;
  }

  /// `text-[21px] sm:text-2xl`
  static double greetingTitleSize(double width) => width >= 390 ? 24.0 : 21.0;

  /// `.icon-neo` : clamp(28px, 7vw, 32px)
  static double iconNeoSize(double width) {
    if (width <= 360) return 28;
    if (width >= 430) return 32;
    return 28 + (width - 360) / 70 * 4;
  }

  static double shellWidthFor(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    return w;
  }
}
