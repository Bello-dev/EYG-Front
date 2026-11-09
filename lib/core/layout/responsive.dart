import 'package:flutter/material.dart';

/// Shared breakpoints for phone / tablet / desktop layouts.
abstract final class AppBreakpoints {
  static const double compact = 600;
  static const double medium = 900;
  static const double expanded = 1200;
}

/// Modest large-screen typography growth, composed with accessibility scaling.
class ResponsiveTextScaler extends TextScaler {
  const ResponsiveTextScaler({required this.system, required this.width});

  final TextScaler system;
  final double width;

  double get _factor => 1 + ((width - 600) / 2400).clamp(0.0, 0.35);

  @override
  double scale(double fontSize) => system.scale(fontSize) * _factor;

  @override
  double get textScaleFactor => scale(14) / 14;
}

extension ResponsiveContext on BuildContext {
  Size get screenSize => MediaQuery.sizeOf(this);

  double get screenWidth => screenSize.width;

  double get screenHeight => screenSize.height;

  EdgeInsets get viewPadding => MediaQuery.paddingOf(this);

  EdgeInsets get viewInsets => MediaQuery.viewInsetsOf(this);

  bool get isCompactWidth => screenWidth < AppBreakpoints.compact;

  bool get isMediumWidth =>
      screenWidth >= AppBreakpoints.compact &&
      screenWidth < AppBreakpoints.medium;

  bool get isExpandedWidth => screenWidth >= AppBreakpoints.medium;

  bool get isCompactHeight => screenHeight < 640;

  /// Pages fill their available space; reading columns can opt into a cap.
  double get contentMaxWidth => double.infinity;

  /// Max width for list/dashboard pages on tablet and desktop.
  double get pageMaxWidth => double.infinity;

  double get pageHorizontalPadding {
    if (screenWidth < 360) return 16;
    if (screenWidth < AppBreakpoints.compact) return 20;
    if (screenWidth < AppBreakpoints.medium) return 32;
    return 48;
  }

  EdgeInsets get listPagePadding => EdgeInsets.fromLTRB(
    pageHorizontalPadding,
    8,
    pageHorizontalPadding,
    viewPadding.bottom + 24,
  );

  EdgeInsets pageInsets({double top = 0, double bottom = 0}) =>
      EdgeInsets.fromLTRB(
        pageHorizontalPadding,
        top,
        pageHorizontalPadding,
        bottom,
      );

  /// 2 columns on phone, 3 on tablet, 4 on desktop.
  int get gridColumns2to4 =>
      responsiveValue(compact: 2, medium: 3, expanded: 4);

  /// 1 column on phone, 2 on tablet+.
  int get gridColumns1to2 =>
      responsiveValue(compact: 1, medium: 2, expanded: 2);

  /// Admin stat cards: 2 on phone, 3 tablet, 4 desktop.
  int get statGridColumns => gridColumns2to4;

  double get bottomSheetHeightFactor => isCompactHeight ? 0.92 : 0.75;

  T responsiveValue<T>({required T compact, T? medium, T? expanded}) {
    if (screenWidth >= AppBreakpoints.expanded && expanded != null) {
      return expanded;
    }
    if (screenWidth >= AppBreakpoints.compact && medium != null) {
      return medium;
    }
    return compact;
  }
}

/// Fills available page width unless a reading-width cap is explicitly supplied.
class ResponsiveContent extends StatelessWidget {
  const ResponsiveContent({
    super.key,
    required this.child,
    this.maxWidth,
    this.alignment = Alignment.topCenter,
  });

  final Widget child;
  final double? maxWidth;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => Align(
    alignment: alignment,
    child: ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: maxWidth ?? context.contentMaxWidth,
      ),
      child: SizedBox(width: double.infinity, child: child),
    ),
  );
}

/// Full-width page body with an optional explicit reading-width cap.
class ResponsiveWidthLimiter extends StatelessWidget {
  const ResponsiveWidthLimiter({super.key, required this.child, this.maxWidth});

  final Widget child;
  final double? maxWidth;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth ?? context.pageMaxWidth),
      child: SizedBox(width: double.infinity, child: child),
    ),
  );
}

/// Scrollable page body with keyboard-safe padding and optional min height.
class ResponsiveScrollPage extends StatelessWidget {
  const ResponsiveScrollPage({
    super.key,
    required this.child,
    this.padding,
    this.minHeight,
    this.centerContent = true,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double? minHeight;
  final bool centerContent;

  @override
  Widget build(BuildContext context) {
    final horizontal = context.pageHorizontalPadding;
    final bottomInset = context.viewInsets.bottom;
    final keyboardOpen = bottomInset > 0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final resolvedMinHeight =
            minHeight ??
            (keyboardOpen ? 0.0 : constraints.maxHeight).clamp(
              0.0,
              double.infinity,
            );

        final content = centerContent ? ResponsiveContent(child: child) : child;

        return SingleChildScrollView(
          padding:
              padding ??
              EdgeInsets.fromLTRB(
                horizontal,
                keyboardOpen || context.isCompactHeight ? 8 : 16,
                horizontal,
                16 + bottomInset,
              ),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: resolvedMinHeight),
            child: content,
          ),
        );
      },
    );
  }
}

/// Standard scroll page: responsive padding + width limit for list/dashboard UIs.
class ResponsivePageScroll extends StatelessWidget {
  const ResponsivePageScroll({
    super.key,
    required this.child,
    this.padding,
    this.physics,
    this.controller,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final ScrollPhysics? physics;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    controller: controller,
    physics: physics ?? const AlwaysScrollableScrollPhysics(),
    padding: padding ?? context.listPagePadding,
    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
    child: ResponsiveWidthLimiter(child: child),
  );
}

/// Footer row that wraps on very narrow widths.
class ResponsiveFooterActions extends StatelessWidget {
  const ResponsiveFooterActions({
    super.key,
    required this.leading,
    required this.action,
    this.alignment = WrapAlignment.center,
  });

  final Widget leading;
  final Widget action;
  final WrapAlignment alignment;

  @override
  Widget build(BuildContext context) {
    if (context.screenWidth < 360) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [leading, action],
      );
    }

    return Wrap(
      alignment: alignment,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      runSpacing: 4,
      children: [leading, action],
    );
  }
}

/// Builds a responsive grid delegate for card grids (shop, admin, etc.).
SliverGridDelegate responsiveCardGridDelegate(BuildContext context) =>
    SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: context.gridColumns2to4,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: context.responsiveValue(
        compact: 0.78,
        medium: 0.85,
        expanded: 0.9,
      ),
    );

/// Grid for action/stat cards that must never force horizontal scrolling.
class ResponsiveWrapGrid extends StatelessWidget {
  const ResponsiveWrapGrid({
    super.key,
    required this.children,
    this.spacing = 12,
    this.runSpacing = 12,
    this.minItemWidth = 140,
    this.maxColumns,
  });

  final List<Widget> children;
  final double spacing;
  final double runSpacing;
  final double minItemWidth;
  final int? maxColumns;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (children.isEmpty) return const SizedBox.shrink();
      final availableWidth = constraints.maxWidth.isFinite
          ? constraints.maxWidth
          : context.screenWidth - (context.pageHorizontalPadding * 2);
      final rawColumns = ((availableWidth + spacing) / (minItemWidth + spacing))
          .floor()
          .clamp(1, maxColumns ?? 4);
      final columns = rawColumns > children.length
          ? children.length
          : rawColumns;
      final itemWidth = (availableWidth - (spacing * (columns - 1))) / columns;

      return Wrap(
        spacing: spacing,
        runSpacing: runSpacing,
        children: [
          for (final child in children)
            SizedBox(width: itemWidth.clamp(0, availableWidth), child: child),
        ],
      );
    },
  );
}

/// Metadata row that automatically wraps on narrow screens.
class ResponsiveMetaWrap extends StatelessWidget {
  const ResponsiveMetaWrap({
    super.key,
    required this.children,
    this.spacing = 8,
    this.runSpacing = 8,
  });

  final List<Widget> children;
  final double spacing;
  final double runSpacing;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: spacing,
    runSpacing: runSpacing,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: children,
  );
}
