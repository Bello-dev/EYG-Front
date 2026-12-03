import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/home/widgets/bottom_nav_bar.dart';
import '../di/current_user_provider.dart';
import '../layout/horizontal_menu.dart';
import '../platform/system_bars.dart';
import '../router/app_router.dart';
import '../widgets/local_cached_image.dart';
import 'neo_layout.dart';
import 'neo_primitives.dart';
import 'neo_tokens.dart';

/// Full-width subpage with shared header, content and bottom navigation.
class NeoPageScaffold extends ConsumerWidget {
  const NeoPageScaffold({
    super.key,
    required this.title,
    this.eyebrow,
    this.subtitle,
    this.children,
    this.body,
    this.actions = const [],
    this.onRefresh,
    this.bottomBar,
    this.showNav = true,
    this.navIndex = -1,
    this.onBack,
    this.showBack = true,
    this.sectionGap = MaquetteLayout.sectionGap,
    this.maxWidth = double.infinity,
  }) : assert(children != null || body != null);

  final String title;
  final String? eyebrow;
  final String? subtitle;
  final List<Widget>? children;
  final Widget? body;
  final List<Widget> actions;
  final Future<void> Function()? onRefresh;
  final Widget? bottomBar;
  final bool showNav;
  final int navIndex;
  final VoidCallback? onBack;
  final bool showBack;
  final double sectionGap;
  final double maxWidth;

  void _back(BuildContext context) {
    if (onBack != null) return onBack!();
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(RoutePaths.home);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth;
      final h = MaquetteLayout.horizontalFor(width);
      var content =
          body ??
          ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(h, 12, h, bottomBar == null ? 28 : 12),
            children: [
              for (var i = 0; i < children!.length; i++) ...[
                if (i > 0) SizedBox(height: sectionGap),
                children![i],
              ],
            ],
          );
      if (onRefresh != null) {
        content = RefreshIndicator(
          color: NeoColors.primary,
          onRefresh: onRefresh!,
          child: content,
        );
      }
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: showNav ? systemBarsOnDarkNav : systemBarsOnLight,
        child: Scaffold(
          backgroundColor: NeoColors.bg,
          bottomNavigationBar: showNav
              ? BottomNavBar(
                  currentIndex: navIndex,
                  items: homeNavItems(
                    ref.watch(currentUserProvider).valueOrNull?.role,
                  ),
                  onTap: (index) => context.go(
                    index == 0
                        ? RoutePaths.home
                        : '${RoutePaths.home}?tab=$index',
                  ),
                )
              : null,
          body: SafeArea(
            bottom: !showNav,
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: Column(
                  children: [
                    _NeoPageHeader(
                      title: title,
                      eyebrow: eyebrow,
                      subtitle: subtitle,
                      actions: actions,
                      showBack: showBack,
                      onBack: () => _back(context),
                      horizontal: h,
                    ),
                    Expanded(child: content),
                    if (bottomBar != null)
                      Container(
                        padding: EdgeInsets.fromLTRB(h, 10, h, 12),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          border: Border(
                            top: BorderSide(color: NeoColors.edge, width: 2),
                          ),
                        ),
                        child: bottomBar,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _NeoPageHeader extends StatelessWidget {
  const _NeoPageHeader({
    required this.title,
    required this.actions,
    required this.showBack,
    required this.onBack,
    required this.horizontal,
    this.eyebrow,
    this.subtitle,
  });

  final String title;
  final String? eyebrow;
  final String? subtitle;
  final List<Widget> actions;
  final bool showBack;
  final VoidCallback onBack;
  final double horizontal;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: EdgeInsets.fromLTRB(horizontal, 10, horizontal, 10),
    decoration: const BoxDecoration(
      color: NeoColors.bg,
      border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0), width: 2)),
    ),
    child: Row(
      children: [
        if (showBack) ...[
          NeoIconButton(
            icon: Icons.arrow_back,
            onTap: onBack,
            tooltip: context.tr('common.back'),
          ),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if ((eyebrow ?? '').isNotEmpty)
                Text(eyebrow!.toUpperCase(), style: NeoText.eyebrow),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: NeoText.title,
              ),
              if ((subtitle ?? '').isNotEmpty)
                Text(
                  subtitle!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: NeoText.muted,
                ),
            ],
          ),
        ),
        for (final action in actions) ...[const SizedBox(width: 6), action],
      ],
    ),
  );
}

/// En-tête 3D utilisable comme `Scaffold.appBar` (écrans à Scaffold existant).
class NeoAppBar extends StatelessWidget implements PreferredSizeWidget {
  const NeoAppBar({
    super.key,
    required this.title,
    this.eyebrow,
    this.fallbackRoute,
    this.actions = const [],
    this.onBack,
    this.showBack = true,
  });

  final Widget title;
  final String? eyebrow;
  final String? fallbackRoute;
  final List<Widget> actions;
  final VoidCallback? onBack;
  final bool showBack;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final h = MaquetteLayout.horizontalFor(MediaQuery.sizeOf(context).width);
    return SafeArea(
      bottom: false,
      child: Container(
        height: 64,
        padding: EdgeInsets.symmetric(horizontal: h),
        decoration: const BoxDecoration(
          color: NeoColors.bg,
          border: Border(
            bottom: BorderSide(color: Color(0xFFE2E8F0), width: 2),
          ),
        ),
        child: Row(
          children: [
            if (showBack) ...[
              NeoIconButton(
                icon: Icons.arrow_back,
                tooltip: context.tr('common.back'),
                onTap:
                    onBack ??
                    () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go(fallbackRoute ?? RoutePaths.home);
                      }
                    },
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if ((eyebrow ?? '').isNotEmpty &&
                      MediaQuery.textScalerOf(context).scale(16) <= 24)
                    Text(eyebrow!.toUpperCase(), style: NeoText.eyebrow),
                  DefaultTextStyle.merge(
                    style: NeoText.title.copyWith(fontSize: 16),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    child: title,
                  ),
                ],
              ),
            ),
            for (final action in actions) ...[const SizedBox(width: 6), action],
          ],
        ),
      ),
    );
  }
}

/// Point d’ancrage historique : le style 3D vient désormais du thème global de l’app.
class NeoFormTheme extends StatelessWidget {
  const NeoFormTheme({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// Grand bouton 3D à rebord avec état chargement et désactivé.
class NeoActionButton extends StatefulWidget {
  const NeoActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.enabled = true,
    this.icon,
    this.color = NeoColors.primary,
    this.ledge = NeoColors.ledgeBlue,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final bool enabled;
  final IconData? icon;
  final Color color;
  final Color ledge;

  @override
  State<NeoActionButton> createState() => _NeoActionButtonState();
}

class _NeoActionButtonState extends State<NeoActionButton> {
  var _down = false;

  bool get _active =>
      widget.enabled && !widget.loading && widget.onPressed != null;

  @override
  Widget build(BuildContext context) {
    final color = _active || widget.loading
        ? widget.color
        : const Color(0xFFCBD5E1);
    final ledge = _active || widget.loading
        ? widget.ledge
        : const Color(0xFF94A3B8);
    return Semantics(
      button: true,
      enabled: _active,
      label: widget.label,
      child: GestureDetector(
        onTapDown: _active ? (_) => setState(() => _down = true) : null,
        onTapCancel: () => setState(() => _down = false),
        onTapUp: _active
            ? (_) {
                setState(() => _down = false);
                widget.onPressed!();
              }
            : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 80),
          width: double.infinity,
          transform: Matrix4.translationValues(0, _down ? 3 : 0, 0),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.25),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(color: ledge, offset: Offset(0, _down ? 0.5 : 4)),
            ],
          ),
          child: widget.loading
              ? const Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: Colors.white,
                    ),
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (widget.icon != null) ...[
                      Icon(widget.icon, size: 18, color: Colors.white),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Text(
                        widget.label.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Outfit',
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                          letterSpacing: 0.5,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Bouton icône carré à rebord (`icon-neo`).
class NeoIconButton extends StatefulWidget {
  const NeoIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.color = NeoColors.primary,
    this.size,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final Color color;
  final double? size;

  @override
  State<NeoIconButton> createState() => _NeoIconButtonState();
}

class _NeoIconButtonState extends State<NeoIconButton> {
  var _down = false;

  @override
  Widget build(BuildContext context) {
    final side =
        widget.size ??
        MaquetteLayout.iconNeoSize(MediaQuery.sizeOf(context).width) + 2;
    final button = GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) {
        setState(() => _down = false);
        widget.onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        width: side,
        height: side,
        transform: Matrix4.translationValues(0, _down ? 2 : 0, 0),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: NeoColors.edge, width: 2),
          boxShadow: [
            BoxShadow(
              color: NeoColors.ledge,
              offset: Offset(0, _down ? 0.5 : 2.5),
            ),
          ],
        ),
        child: Icon(widget.icon, size: 18, color: widget.color),
      ),
    );
    if (widget.tooltip == null) return button;
    return Semantics(
      button: true,
      label: widget.tooltip,
      child: Tooltip(message: widget.tooltip, child: button),
    );
  }
}

/// Titre de section avec action optionnelle à droite.
class NeoSectionTitle extends StatelessWidget {
  const NeoSectionTitle(this.title, {super.key, this.trailing, this.icon});

  final String title;
  final Widget? trailing;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      if (icon != null) ...[
        Icon(icon, size: 18, color: NeoColors.primary),
        const SizedBox(width: 6),
      ],
      Expanded(child: Text(title, style: NeoText.heading)),
      ?trailing,
    ],
  );
}

/// Ligne de liste dans une carte : pastille, titre, sous-titre, fin de ligne.
class NeoListRow extends StatelessWidget {
  const NeoListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.showDivider = true,
    this.titleColor = NeoColors.ink,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool showDivider;
  final Color titleColor;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: showDivider
          ? const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: Color(0xFFF1F5F9), width: 1.5),
              ),
            )
          : null,
      child: Row(
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 10)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: NeoText.strong.copyWith(color: titleColor),
                ),
                if ((subtitle ?? '').isNotEmpty)
                  Text(
                    subtitle!,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: NeoText.muted,
                  ),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
          if (trailing == null && onTap != null)
            const Icon(Icons.chevron_right, size: 18, color: NeoColors.faint),
        ],
      ),
    ),
  );
}

/// Pastille ronde : photo de profil réelle, initiales si elle manque.
class NeoInitials extends StatelessWidget {
  const NeoInitials(
    this.name, {
    super.key,
    this.color = NeoColors.primary,
    this.size = 34,
    this.photoUrl,
  });

  final String name;
  final Color color;
  final double size;
  final String? photoUrl;

  static String initialsOf(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final initials = Text(
      initialsOf(name),
      style: TextStyle(
        fontFamily: 'Outfit',
        fontWeight: FontWeight.w800,
        fontSize: size * 0.36,
        color: color,
      ),
    );
    final frame = BoxDecoration(
      color: color.withValues(alpha: 0.12),
      shape: BoxShape.circle,
      border: Border.all(color: color.withValues(alpha: 0.35), width: 2),
    );
    final url = photoUrl?.trim() ?? '';
    if (url.isEmpty) {
      return Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: frame,
        child: initials,
      );
    }
    return Container(
      width: size,
      height: size,
      decoration: frame,
      clipBehavior: Clip.antiAlias,
      child: LocalCachedImage(
        url: url,
        cacheKey: 'neo-avatar-$url',
        width: size,
        height: size,
        fit: BoxFit.cover,
        fallback: Center(child: initials),
      ),
    );
  }
}

/// Pastille de statut colorée (Validé, En attente, Rejeté…).
class NeoStatusPill extends StatelessWidget {
  const NeoStatusPill({
    super.key,
    required this.label,
    this.tone = NeoTone.neutral,
  });

  final String label;
  final NeoTone tone;

  @override
  Widget build(BuildContext context) {
    final (bg, edge, ink) = switch (tone) {
      NeoTone.success => (
        NeoColors.greenSoft,
        NeoColors.greenEdge,
        NeoColors.green,
      ),
      NeoTone.warning => (
        const Color(0xFFFFFBEB),
        const Color(0xFFFDE68A),
        const Color(0xFFB45309),
      ),
      NeoTone.danger => (
        NeoColors.orangeSoft,
        NeoColors.orangeEdge,
        NeoColors.accent,
      ),
      NeoTone.info => (
        NeoColors.blueSoft,
        NeoColors.blueEdge,
        NeoColors.primary,
      ),
      NeoTone.neutral => (NeoColors.soft, NeoColors.edge, NeoColors.muted),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: edge, width: 1.5),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: ink,
        ),
      ),
    );
  }
}

enum NeoTone { success, warning, danger, info, neutral }

/// Tuile chiffre clé (scorecard).
class NeoStatTile extends StatelessWidget {
  const NeoStatTile({
    super.key,
    required this.value,
    required this.label,
    this.color = NeoColors.primary,
    this.icon,
  });

  final String value;
  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: NeoColors.edge, width: 2),
      boxShadow: const [
        BoxShadow(color: NeoColors.ledge, offset: Offset(0, 3)),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: Text(
                value,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontWeight: FontWeight.w800,
                  fontSize: 20,
                  color: color,
                ),
              ),
            ),
          ],
        ),
        Text(
          label,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: NeoText.muted.copyWith(fontSize: 10.5),
        ),
      ],
    ),
  );
}

/// Grille 2 ou 3 colonnes de [NeoStatTile].
class NeoStatGrid extends StatelessWidget {
  const NeoStatGrid({super.key, required this.tiles, this.columns = 2});

  final List<Widget> tiles;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < tiles.length; i += columns) {
      rows.add(
        Padding(
          padding: EdgeInsets.only(top: i == 0 ? 0 : 8),
          child: Row(
            children: [
              for (var j = 0; j < columns; j++) ...[
                if (j > 0) const SizedBox(width: 8),
                Expanded(
                  child: i + j < tiles.length
                      ? tiles[i + j]
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}

class NeoEmptyState extends StatelessWidget {
  const NeoEmptyState({
    super.key,
    required this.title,
    this.message,
    this.icon = Icons.inbox_outlined,
    this.action,
  });

  final String title;
  final String? message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) => NeoCard(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
    child: Column(
      children: [
        Container(
          width: 52,
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: NeoColors.blueSoft,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: NeoColors.blueEdge, width: 2),
            boxShadow: const [
              BoxShadow(color: NeoColors.blueEdge, offset: Offset(0, 3)),
            ],
          ),
          child: Icon(icon, size: 26, color: NeoColors.primary),
        ),
        const SizedBox(height: 10),
        Text(title, textAlign: TextAlign.center, style: NeoText.heading),
        if ((message ?? '').isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(message!, textAlign: TextAlign.center, style: NeoText.muted),
        ],
        if (action != null) ...[const SizedBox(height: 12), action!],
      ],
    ),
  );
}

class NeoErrorState extends StatelessWidget {
  const NeoErrorState({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => NeoEmptyState(
    title: context.tr('common.loading_failed'),
    message: message,
    icon: Icons.cloud_off,
    action: onRetry == null
        ? null
        : LedgeButton(
            label: context.tr('common.retry'),
            icon: Icons.refresh,
            color: NeoColors.primary,
            ledge: NeoColors.ledgeBlue,
            onPressed: onRetry!,
          ),
  );
}

class NeoLoadingState extends StatelessWidget {
  const NeoLoadingState({super.key, this.label});

  final String? label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 40),
    child: Column(
      children: [
        const SizedBox(
          width: 28,
          height: 28,
          child: CircularProgressIndicator(
            strokeWidth: 3,
            color: NeoColors.primary,
          ),
        ),
        if (label != null) ...[
          const SizedBox(height: 10),
          Text(label!, style: NeoText.muted),
        ],
      ],
    ),
  );
}

/// Rangée de chips filtres défilant horizontalement.
class NeoFilterChips<T> extends StatelessWidget {
  const NeoFilterChips({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => HorizontalMenuBar(
    spacing: 6,
    children: [
      for (final entry in options.entries)
        NeoChip(
          label: entry.value,
          primary: entry.key == value,
          onTap: () => onChanged(entry.key),
        ),
    ],
  );
}

/// Paire libellé / valeur (fiches détail).
class NeoInfoLine extends StatelessWidget {
  const NeoInfoLine({
    super.key,
    required this.label,
    required this.value,
    this.icon,
  });

  final String label;
  final String value;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 16, color: NeoColors.primary),
          const SizedBox(width: 8),
        ],
        SizedBox(width: 110, child: Text(label, style: NeoText.muted)),
        Expanded(
          child: Text(value.isEmpty ? '—' : value, style: NeoText.strong),
        ),
      ],
    ),
  );
}
