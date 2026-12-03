import 'package:flutter/material.dart';

import '../neo/neo_shapes.dart';
import '../platform/system_bars.dart';
import 'app_colors.dart';
import 'app_text_styles.dart';

/// Omundu theme configuration.
abstract class AppTheme {
  // ============================================
  // LIGHT THEME
  // ============================================

  static const _outfit = 'Outfit';
  static const _ink = Color(0xFF0A2540);
  static const _muted = Color(0xFF5B6A70);
  static const _edge = Color(0xFFE5EAF2);
  static const _ledge = Color(0xFFC5D0E0);
  static const _ledgeBlue = Color(0xFF0A3A6E);
  static const _ledgeOrange = Color(0xFFB23B10);
  static const _bg = Color(0xFFF2F5FA);

  static const _buttonLabel = TextStyle(
    fontFamily: _outfit,
    fontWeight: FontWeight.w800,
    fontSize: 14,
    letterSpacing: 0.4,
  );

  static WidgetStateProperty<OutlinedBorder> _ledgeShape({
    Color ledge = _ledgeBlue,
    BorderSide side = BorderSide.none,
    double radius = 12,
    double depth = 4,
  }) => WidgetStateProperty.resolveWith(
    (states) => NeoLedgeBorder(
      side: side,
      borderRadius: BorderRadius.circular(radius),
      ledgeColor: states.contains(WidgetState.disabled)
          ? const Color(0xFF94A3B8)
          : ledge,
      depth: states.contains(WidgetState.pressed) ? 1 : depth,
    ),
  );

  static TextStyle _title(TextStyle base) => base.copyWith(
    fontFamily: _outfit,
    fontWeight: FontWeight.w800,
    color: _ink,
  );

  static ThemeData get lightTheme => ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    fontFamily: 'Inter',

    colorScheme: const ColorScheme.light(
      primary: AppColors.primary,
      primaryContainer: Color(0xFFEFF6FF),
      onPrimaryContainer: AppColors.primaryDark,
      secondary: AppColors.orange,
      onSecondary: AppColors.white,
      secondaryContainer: Color(0xFFFFF7ED),
      onSecondaryContainer: AppColors.orangeDark,
      tertiary: AppColors.impact,
      onTertiary: AppColors.white,
      tertiaryContainer: Color(0xFFF0FDF4),
      onTertiaryContainer: AppColors.impactDark,
      error: AppColors.orange,
      errorContainer: Color(0xFFFFF7ED),
      onErrorContainer: AppColors.orange,
      onSurface: _ink,
      surfaceContainerLowest: AppColors.white,
      surfaceContainerLow: AppColors.white,
      surfaceContainer: AppColors.white,
      surfaceContainerHigh: AppColors.white,
      surfaceContainerHighest: Color(0xFFF8FAFC),
      onSurfaceVariant: _muted,
      outline: _edge,
      outlineVariant: _edge,
      shadow: _ledge,
      surfaceTint: Colors.transparent,
    ),

    scaffoldBackgroundColor: _bg,
    canvasColor: _bg,

    appBarTheme: const AppBarTheme(
      systemOverlayStyle: systemBarsOnLight,
      backgroundColor: _bg,
      foregroundColor: _ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      surfaceTintColor: Colors.transparent,
      shape: Border(bottom: BorderSide(color: Color(0xFFE2E8F0), width: 2)),
      titleTextStyle: TextStyle(
        fontFamily: _outfit,
        fontWeight: FontWeight.w800,
        fontSize: 18,
        color: _ink,
      ),
      iconTheme: IconThemeData(color: AppColors.primary),
      actionsIconTheme: IconThemeData(color: AppColors.primary),
    ),

    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: AppColors.primaryDeep,
      selectedItemColor: AppColors.white,
      unselectedItemColor: Color(0xFF93C5FD),
      type: BottomNavigationBarType.fixed,
      elevation: 0,
    ),

    cardTheme: const CardThemeData(
      color: AppColors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      shape: NeoLedgeBorder(
        side: BorderSide(color: _edge, width: 2),
        borderRadius: BorderRadius.all(Radius.circular(18)),
      ),
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled)
              ? const Color(0xFFCBD5E1)
              : AppColors.primary,
        ),
        foregroundColor: const WidgetStatePropertyAll(AppColors.white),
        elevation: const WidgetStatePropertyAll(0),
        shadowColor: const WidgetStatePropertyAll(Colors.transparent),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
        textStyle: const WidgetStatePropertyAll(_buttonLabel),
        shape: _ledgeShape(
          side: BorderSide(
            color: Colors.white.withValues(alpha: 0.25),
            width: 1.5,
          ),
        ),
      ),
    ),

    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled)
              ? const Color(0xFFCBD5E1)
              : AppColors.primary,
        ),
        foregroundColor: const WidgetStatePropertyAll(AppColors.white),
        elevation: const WidgetStatePropertyAll(0),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
        textStyle: const WidgetStatePropertyAll(_buttonLabel),
        shape: _ledgeShape(
          side: BorderSide(
            color: Colors.white.withValues(alpha: 0.25),
            width: 1.5,
          ),
        ),
      ),
    ),

    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: const WidgetStatePropertyAll(AppColors.white),
        foregroundColor: const WidgetStatePropertyAll(AppColors.primary),
        elevation: const WidgetStatePropertyAll(0),
        side: const WidgetStatePropertyAll(BorderSide.none),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
        textStyle: const WidgetStatePropertyAll(_buttonLabel),
        shape: _ledgeShape(
          ledge: _ledge,
          side: const BorderSide(color: _edge, width: 2),
          depth: 3,
        ),
      ),
    ),

    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primary,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        textStyle: const TextStyle(
          fontFamily: _outfit,
          fontWeight: FontWeight.w700,
          fontSize: 13.5,
        ),
      ),
    ),

    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: AppColors.primary),
    ),

    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.orange,
      foregroundColor: AppColors.white,
      elevation: 0,
      focusElevation: 0,
      hoverElevation: 0,
      highlightElevation: 0,
      shape: NeoLedgeBorder(
        ledgeColor: _ledgeOrange,
        borderRadius: BorderRadius.all(Radius.circular(16)),
      ),
    ),

    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: AppColors.white,
      isDense: true,
      contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: NeoInputBorder(),
      enabledBorder: NeoInputBorder(),
      disabledBorder: NeoInputBorder(depth: 0),
      focusedBorder: NeoInputBorder(
        borderSide: BorderSide(color: AppColors.primary, width: 2),
        ledgeColor: Color(0xFFBFDBFE),
      ),
      errorBorder: NeoInputBorder(
        borderSide: BorderSide(color: AppColors.orange, width: 2),
        ledgeColor: Color(0xFFFED7AA),
      ),
      focusedErrorBorder: NeoInputBorder(
        borderSide: BorderSide(color: AppColors.orange, width: 2),
        ledgeColor: Color(0xFFFED7AA),
      ),
      hintStyle: TextStyle(
        fontFamily: 'Inter',
        fontSize: 13,
        color: Color(0xFF94A3B8),
      ),
      labelStyle: TextStyle(
        fontFamily: 'Inter',
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: _muted,
      ),
      floatingLabelStyle: TextStyle(
        fontFamily: 'Inter',
        fontWeight: FontWeight.w700,
        color: AppColors.primary,
      ),
      errorStyle: TextStyle(
        fontFamily: 'Inter',
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: AppColors.orange,
      ),
      prefixIconColor: AppColors.primary,
      suffixIconColor: _muted,
    ),

    dropdownMenuTheme: const DropdownMenuThemeData(
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.white,
        border: NeoInputBorder(),
        enabledBorder: NeoInputBorder(),
        focusedBorder: NeoInputBorder(
          borderSide: BorderSide(color: AppColors.primary, width: 2),
          ledgeColor: Color(0xFFBFDBFE),
        ),
      ),
      menuStyle: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(AppColors.white),
        elevation: WidgetStatePropertyAll(0),
        shape: WidgetStatePropertyAll(
          NeoLedgeBorder(
            side: BorderSide(color: _edge, width: 2),
            borderRadius: BorderRadius.all(Radius.circular(14)),
            depth: 3,
          ),
        ),
      ),
    ),

    menuTheme: const MenuThemeData(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(AppColors.white),
        elevation: WidgetStatePropertyAll(0),
        shape: WidgetStatePropertyAll(
          NeoLedgeBorder(
            side: BorderSide(color: _edge, width: 2),
            borderRadius: BorderRadius.all(Radius.circular(14)),
            depth: 3,
          ),
        ),
      ),
    ),

    popupMenuTheme: const PopupMenuThemeData(
      color: AppColors.white,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      shape: NeoLedgeBorder(
        side: BorderSide(color: _edge, width: 2),
        borderRadius: BorderRadius.all(Radius.circular(14)),
        depth: 3,
      ),
      textStyle: TextStyle(
        fontFamily: 'Inter',
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: _ink,
      ),
    ),

    dialogTheme: const DialogThemeData(
      backgroundColor: AppColors.white,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      shape: NeoLedgeBorder(
        side: BorderSide(color: _edge, width: 2),
        borderRadius: BorderRadius.all(Radius.circular(24)),
        depth: 5,
      ),
      titleTextStyle: TextStyle(
        fontFamily: _outfit,
        fontWeight: FontWeight.w800,
        fontSize: 18,
        color: _ink,
      ),
      contentTextStyle: TextStyle(
        fontFamily: 'Inter',
        fontSize: 13,
        height: 1.45,
        color: _ink,
      ),
      barrierColor: Color(0x8C0A2540),
    ),

    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.white,
      modalBackgroundColor: AppColors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      modalElevation: 0,
      modalBarrierColor: Color(0x8C0A2540),
      showDragHandle: true,
      dragHandleColor: Color(0xFFE2E8F0),
      shape: RoundedRectangleBorder(
        side: BorderSide(color: _edge, width: 2),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),

    tabBarTheme: const TabBarThemeData(
      indicator: ShapeDecoration(
        color: AppColors.primary,
        shape: NeoLedgeBorder(ledgeColor: _ledgeBlue, depth: 3),
      ),
      indicatorSize: TabBarIndicatorSize.tab,
      labelColor: AppColors.white,
      unselectedLabelColor: _muted,
      labelStyle: TextStyle(
        fontFamily: _outfit,
        fontWeight: FontWeight.w800,
        fontSize: 13,
      ),
      unselectedLabelStyle: TextStyle(
        fontFamily: _outfit,
        fontWeight: FontWeight.w700,
        fontSize: 13,
      ),
      dividerColor: Colors.transparent,
      overlayColor: WidgetStatePropertyAll(Colors.transparent),
      splashFactory: NoSplash.splashFactory,
    ),

    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? AppColors.primary
              : AppColors.white,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? AppColors.white
              : AppColors.primary,
        ),
        side: const WidgetStatePropertyAll(BorderSide(color: _edge, width: 2)),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(
            fontFamily: _outfit,
            fontWeight: FontWeight.w800,
            fontSize: 13,
          ),
        ),
      ),
    ),

    chipTheme: const ChipThemeData(
      backgroundColor: AppColors.white,
      selectedColor: Color(0xFFEFF6FF),
      disabledColor: Color(0xFFF8FAFC),
      side: BorderSide(color: _edge, width: 2),
      labelStyle: TextStyle(
        fontFamily: 'Inter',
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: AppColors.primary,
      ),
      shape: NeoLedgeBorder(depth: 2.5),
      elevation: 0,
      pressElevation: 0,
    ),

    listTileTheme: const ListTileThemeData(
      iconColor: AppColors.primary,
      titleTextStyle: TextStyle(
        fontFamily: 'Inter',
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: _ink,
      ),
      subtitleTextStyle: TextStyle(
        fontFamily: 'Inter',
        fontSize: 12,
        color: _muted,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
    ),

    expansionTileTheme: const ExpansionTileThemeData(
      shape: Border(),
      collapsedShape: Border(),
      iconColor: AppColors.primary,
      collapsedIconColor: AppColors.primary,
    ),

    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(AppColors.white),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? AppColors.impact
            : const Color(0xFFCBD5E1),
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),

    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? AppColors.impact
            : AppColors.white,
      ),
      checkColor: const WidgetStatePropertyAll(AppColors.white),
      side: const BorderSide(color: _edge, width: 2),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(6)),
      ),
    ),

    radioTheme: const RadioThemeData(
      fillColor: WidgetStatePropertyAll(AppColors.primary),
    ),

    sliderTheme: const SliderThemeData(
      activeTrackColor: AppColors.primary,
      inactiveTrackColor: Color(0xFFE8EEF6),
      thumbColor: AppColors.primary,
      trackHeight: 8,
    ),

    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.primary,
      linearTrackColor: Color(0xFFE8EEF6),
      linearMinHeight: 8,
      borderRadius: BorderRadius.all(Radius.circular(999)),
      circularTrackColor: Color(0xFFE8EEF6),
    ),

    snackBarTheme: const SnackBarThemeData(
      backgroundColor: _ink,
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      actionTextColor: Color(0xFFFFB804),
      contentTextStyle: TextStyle(
        fontFamily: 'Inter',
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.white,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(14)),
      ),
    ),

    tooltipTheme: const TooltipThemeData(
      decoration: BoxDecoration(
        color: _ink,
        borderRadius: BorderRadius.all(Radius.circular(8)),
      ),
      textStyle: TextStyle(
        fontFamily: 'Inter',
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: AppColors.white,
      ),
    ),

    datePickerTheme: const DatePickerThemeData(
      backgroundColor: AppColors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: NeoLedgeBorder(
        side: BorderSide(color: _edge, width: 2),
        borderRadius: BorderRadius.all(Radius.circular(24)),
        depth: 5,
      ),
      headerBackgroundColor: AppColors.primary,
      headerForegroundColor: AppColors.white,
      headerHeadlineStyle: TextStyle(
        fontFamily: _outfit,
        fontWeight: FontWeight.w800,
        fontSize: 22,
      ),
      todayBorder: BorderSide(color: AppColors.primary, width: 2),
    ),

    timePickerTheme: const TimePickerThemeData(
      backgroundColor: AppColors.white,
      elevation: 0,
      shape: NeoLedgeBorder(
        side: BorderSide(color: _edge, width: 2),
        borderRadius: BorderRadius.all(Radius.circular(24)),
        depth: 5,
      ),
      dialBackgroundColor: Color(0xFFEFF6FF),
      hourMinuteShape: NeoLedgeBorder(
        side: BorderSide(color: _edge, width: 2),
        depth: 3,
      ),
      dayPeriodShape: NeoLedgeBorder(
        side: BorderSide(color: _edge, width: 2),
        depth: 3,
      ),
    ),

    searchBarTheme: const SearchBarThemeData(
      elevation: WidgetStatePropertyAll(0),
      backgroundColor: WidgetStatePropertyAll(AppColors.white),
      shape: WidgetStatePropertyAll(
        NeoLedgeBorder(side: BorderSide(color: _edge, width: 2), depth: 3),
      ),
    ),

    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: AppColors.primaryDeep,
      indicatorColor: AppColors.primary,
      elevation: 0,
    ),

    dividerTheme: const DividerThemeData(color: _edge, thickness: 1.5),

    textTheme: TextTheme(
      headlineLarge: _title(AppTextStyles.headlineLarge),
      headlineMedium: _title(AppTextStyles.headlineMedium),
      headlineSmall: _title(AppTextStyles.headlineSmall),
      titleLarge: _title(AppTextStyles.titleLarge),
      titleMedium: _title(AppTextStyles.titleMedium),
      titleSmall: _title(AppTextStyles.titleSmall),
      bodyMedium: AppTextStyles.bodyMedium,
      bodyLarge: AppTextStyles.bodyLarge,
      bodySmall: AppTextStyles.bodySmall,
      labelLarge: AppTextStyles.labelLarge.copyWith(
        fontFamily: _outfit,
        fontWeight: FontWeight.w800,
      ),
      labelMedium: AppTextStyles.labelMedium,
      labelSmall: AppTextStyles.labelSmall,
    ),
  );

  // ============================================
  // DARK THEME
  // ============================================

  static ThemeData get darkTheme => ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    fontFamily: 'Inter',

    // Color Scheme
    colorScheme: const ColorScheme.dark(
      primary: AppColors.integrityLight,
      onPrimary: AppColors.primaryDark,
      primaryContainer: AppColors.primaryDark,
      onPrimaryContainer: AppColors.primaryLight,
      secondary: AppColors.orangeLight,
      onSecondary: AppColors.orangeDark,
      secondaryContainer: AppColors.orangeDark,
      onSecondaryContainer: AppColors.orangeLight,
      tertiary: AppColors.impactLight,
      onTertiary: AppColors.impactDark,
      tertiaryContainer: AppColors.impactDark,
      onTertiaryContainer: AppColors.impactLight,
      error: AppColors.errorLight,
      onError: AppColors.error,
      errorContainer: AppColors.error,
      onErrorContainer: AppColors.errorLight,
      surface: AppColors.surfaceDark,
      surfaceContainerHighest: AppColors.surfaceVariantDark,
      onSurfaceVariant: AppColors.textSecondaryDark,
      outline: AppColors.grey600,
      outlineVariant: AppColors.grey800,
      shadow: AppColors.black,
    ),

    // Scaffold
    scaffoldBackgroundColor: AppColors.backgroundDark,

    // AppBar
    appBarTheme: AppBarTheme(
      systemOverlayStyle: systemBarsOnDark,
      backgroundColor: AppColors.surfaceDark,
      foregroundColor: AppColors.textPrimaryDark,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: AppTextStyles.titleLarge.copyWith(
        color: AppColors.textPrimaryDark,
      ),
      iconTheme: const IconThemeData(color: AppColors.textPrimaryDark),
    ),

    // Bottom Navigation Bar
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: AppColors.surfaceDark,
      selectedItemColor: AppColors.primaryLight,
      unselectedItemColor: AppColors.textSecondaryDark,
      type: BottomNavigationBarType.fixed,
      elevation: 8,
    ),

    // Card
    cardTheme: CardThemeData(
      color: AppColors.surfaceVariantDark,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),

    // Elevated Button
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primaryLight,
        foregroundColor: AppColors.primaryDark,
        elevation: 2,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: AppTextStyles.button,
      ),
    ),

    // Outlined Button
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primaryLight,
        side: const BorderSide(color: AppColors.primaryLight),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: AppTextStyles.button,
      ),
    ),

    // Text Button
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primaryLight,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        textStyle: AppTextStyles.button,
      ),
    ),

    // Input Decoration
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surfaceVariantDark,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.primaryLight, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.errorLight),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.errorLight, width: 2),
      ),
      hintStyle: AppTextStyles.bodyMedium.copyWith(
        color: AppColors.textHintDark,
      ),
      labelStyle: AppTextStyles.bodyMedium.copyWith(
        color: AppColors.textSecondaryDark,
      ),
      errorStyle: AppTextStyles.error.copyWith(color: AppColors.errorLight),
    ),

    // Floating Action Button
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.impactLight,
      foregroundColor: AppColors.impactDark,
      elevation: 4,
    ),

    // Chip
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.surfaceVariantDark,
      selectedColor: AppColors.integrityLight,
      labelStyle: AppTextStyles.labelMedium.copyWith(
        color: AppColors.textPrimaryDark,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),

    // Divider
    dividerTheme: const DividerThemeData(
      color: AppColors.dividerDark,
      thickness: 1,
    ),

    // Progress Indicator
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.primaryLight,
      linearTrackColor: AppColors.grey800,
    ),

    // Text Theme
    textTheme: TextTheme(
      displayLarge: AppTextStyles.displayLarge.copyWith(
        color: AppColors.textPrimaryDark,
      ),
      displayMedium: AppTextStyles.displayMedium.copyWith(
        color: AppColors.textPrimaryDark,
      ),
      displaySmall: AppTextStyles.displaySmall.copyWith(
        color: AppColors.textPrimaryDark,
      ),
      headlineLarge: AppTextStyles.headlineLarge.copyWith(
        color: AppColors.textPrimaryDark,
      ),
      headlineMedium: AppTextStyles.headlineMedium.copyWith(
        color: AppColors.textPrimaryDark,
      ),
      headlineSmall: AppTextStyles.headlineSmall.copyWith(
        color: AppColors.textPrimaryDark,
      ),
      titleLarge: AppTextStyles.titleLarge.copyWith(
        color: AppColors.textPrimaryDark,
      ),
      titleMedium: AppTextStyles.titleMedium.copyWith(
        color: AppColors.textPrimaryDark,
      ),
      titleSmall: AppTextStyles.titleSmall.copyWith(
        color: AppColors.textPrimaryDark,
      ),
      bodyLarge: AppTextStyles.bodyLarge.copyWith(
        color: AppColors.textPrimaryDark,
      ),
      bodyMedium: AppTextStyles.bodyMedium.copyWith(
        color: AppColors.textPrimaryDark,
      ),
      bodySmall: AppTextStyles.bodySmall.copyWith(
        color: AppColors.textSecondaryDark,
      ),
      labelLarge: AppTextStyles.labelLarge.copyWith(
        color: AppColors.textPrimaryDark,
      ),
      labelMedium: AppTextStyles.labelMedium.copyWith(
        color: AppColors.textSecondaryDark,
      ),
      labelSmall: AppTextStyles.labelSmall.copyWith(
        color: AppColors.textSecondaryDark,
      ),
    ),
  );
}
