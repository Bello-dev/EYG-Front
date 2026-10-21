import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/material_symbols_icons.dart';

import 'neo_layout.dart';

/// Overlay plein écran + tiroir bas (`drawer-overlay` / `drawer-card` — Demo.html).
Future<T?> showMaquetteDrawer<T>(
  BuildContext context, {
  required Widget Function(BuildContext context) builder,
  bool barrierDismissible = true,
}) => showGeneralDialog<T>(
  context: context,
  barrierDismissible: barrierDismissible,
  barrierLabel: context.tr('common.close'),
  barrierColor: const Color(0xFF0A2540).withValues(alpha: 0.55),
  transitionDuration: const Duration(milliseconds: 280),
  pageBuilder: (_, _, _) => const SizedBox.shrink(),
  transitionBuilder: (ctx, anim, _, _) {
    final slide = CurvedAnimation(
      parent: anim,
      curve: const Cubic(0.2, 0.9, 0.3, 1),
    );
    return Align(
      alignment: Alignment.bottomCenter,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 1),
          end: Offset.zero,
        ).animate(slide),
        child: builder(ctx),
      ),
    );
  },
);

class MaquetteDrawerCard extends StatelessWidget {
  const MaquetteDrawerCard({
    super.key,
    required this.child,
    this.maxWidth = MaquetteLayout.shellMaxWidth,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Material(
      color: Colors.transparent,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxWidth,
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(16, 14, 16, 16 + bottom),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.fromBorderSide(
              BorderSide(color: Color(0xFFE5EAF2), width: 2),
            ),
            boxShadow: [
              BoxShadow(color: Color(0xFFC5D0E0), offset: Offset(0, -4)),
            ],
          ),
          child: SingleChildScrollView(child: child),
        ),
      ),
    );
  }
}

class MaquetteDrawerHandle extends StatelessWidget {
  const MaquetteDrawerHandle({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: 40,
      height: 4,
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFE2E8F0),
        borderRadius: BorderRadius.circular(999),
      ),
    ),
  );
}

class MaquetteDrawerIconClose extends StatelessWidget {
  const MaquetteDrawerIconClose({super.key});

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(10),
    child: InkWell(
      onTap: () => Navigator.of(context).pop(),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 28,
        height: 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFE5EAF2), width: 2),
          boxShadow: const [
            BoxShadow(color: Color(0xFFC5D0E0), offset: Offset(0, 2.5)),
          ],
        ),
        child: const Icon(Symbols.close, size: 15, color: Color(0xFF0A2540)),
      ),
    ),
  );
}

class MaquetteDrawerIconBadge extends StatelessWidget {
  const MaquetteDrawerIconBadge({
    super.key,
    required this.icon,
    this.iconColor = const Color(0xFF1758A6),
    this.background = const Color(0xFFEFF6FF),
  });

  final IconData icon;
  final Color iconColor;
  final Color background;

  @override
  Widget build(BuildContext context) => Container(
    width: 36,
    height: 36,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: const Color(0xFFE5EAF2), width: 2),
      boxShadow: const [
        BoxShadow(color: Color(0xFFC5D0E0), offset: Offset(0, 2.5)),
      ],
    ),
    child: Icon(icon, size: 20, color: iconColor),
  );
}

class MaquetteDrawerInfoBlock extends StatelessWidget {
  const MaquetteDrawerInfoBlock({
    super.key,
    required this.title,
    required this.body,
    required this.icon,
    this.iconColor = const Color(0xFF259F4A),
  });

  final String title;
  final String body;
  final IconData icon;
  final Color iconColor;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFFF8FAFC),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFE2E8F0)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 15, color: iconColor),
            const SizedBox(width: 6),
            Text(
              title,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontWeight: FontWeight.w800,
                fontSize: 12,
                color: Color(0xFF0A2540),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          body,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 11,
            height: 1.4,
            color: Color(0xFF5B6A70),
          ),
        ),
      ],
    ),
  );
}

/// Toast haut d'écran (`#toast` — Demo.html).
void showMaquetteToast(
  BuildContext context,
  String message, {
  IconData icon = Symbols.check_circle,
  Color iconColor = const Color(0xFFFFB804),
}) {
  final overlay = Overlay.of(context);
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (ctx) => _MaquetteToastLayer(
      message: message,
      icon: icon,
      iconColor: iconColor,
      onDone: () => entry.remove(),
    ),
  );
  overlay.insert(entry);
}

class _MaquetteToastLayer extends StatefulWidget {
  const _MaquetteToastLayer({
    required this.message,
    required this.icon,
    required this.iconColor,
    required this.onDone,
  });

  final String message;
  final IconData icon;
  final Color iconColor;
  final VoidCallback onDone;

  @override
  State<_MaquetteToastLayer> createState() => _MaquetteToastLayerState();
}

class _MaquetteToastLayerState extends State<_MaquetteToastLayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
    reverseDuration: const Duration(milliseconds: 220),
  );

  @override
  void initState() {
    super.initState();
    _controller.forward();
    Future<void>.delayed(const Duration(milliseconds: 2600), () async {
      if (!mounted) return;
      await _controller.reverse();
      widget.onDone();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.only(top: 14),
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              final t = Curves.elasticOut.transform(_controller.value);
              return Transform.translate(
                offset: Offset(0, -160 * (1 - t)),
                child: Opacity(
                  opacity: _controller.value.clamp(0, 1),
                  child: child,
                ),
              );
            },
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width * 0.92,
              ),
              child: Material(
                color: const Color(0xFF0A2540),
                elevation: 8,
                shadowColor: Colors.black26,
                borderRadius: BorderRadius.circular(14),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(widget.icon, size: 17, color: widget.iconColor),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          widget.message,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
