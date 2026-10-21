import 'package:flutter/material.dart';

/// Cartes, pastilles, jours, barre et bouton Continuer de l’accueil.
class NeoCard extends StatelessWidget {
  const NeoCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.borderColor = const Color(0xFFE5EAF2),
    this.gradient,
  });

  final Widget child;
  final EdgeInsets padding;
  final Color borderColor;
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: gradient == null ? Colors.white : null,
      gradient: gradient,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: borderColor, width: 2),
      boxShadow: const [
        BoxShadow(color: Color(0xFFC5D0E0), offset: Offset(0, 4)),
      ],
    ),
    child: child,
  );
}

class NeoChip extends StatefulWidget {
  const NeoChip({
    super.key,
    required this.label,
    this.icon,
    this.done = false,
    this.locked = false,
    this.alert = false,
    this.signal = false,
    this.primary = false,
    this.wide = false,
    this.compact = false,
    this.iconSize = 16,
    this.iconColor,
    this.labelSize,
    this.labelFamily,
    this.onTap,
  });

  final String label;
  final IconData? icon;
  final Color? iconColor;
  final double? labelSize;
  final String? labelFamily;
  final bool done;
  final bool locked;
  final bool alert;
  final bool signal;
  final bool primary;
  final bool wide;
  final bool compact;
  final double iconSize;
  final VoidCallback? onTap;

  @override
  State<NeoChip> createState() => _NeoChipState();
}

class _NeoChipState extends State<NeoChip> {
  var _down = false;

  @override
  Widget build(BuildContext context) {
    final bg = widget.primary
        ? const Color(0xFF1758A6)
        : widget.signal || widget.alert
        ? const Color(0xFFFFF7ED)
        : widget.done
        ? const Color(0xFFF0FDF4)
        : widget.locked
        ? const Color(0xFFF8FAFC)
        : Colors.white;
    final edge = widget.primary
        ? const Color(0xFF1758A6)
        : widget.signal
        ? const Color(0xFFFED7AA)
        : widget.alert
        ? const Color(0xFFFFEDD5)
        : widget.done
        ? const Color(0xFFBBF7D0)
        : widget.locked
        ? const Color(0xFFE2E8F0)
        : const Color(0xFFE5EAF2);
    final shadow = widget.primary
        ? const Color(0xFFC5D0E0)
        : widget.signal
        ? const Color(0xFFC5D0E0)
        : widget.alert
        ? const Color(0xFFFED7AA)
        : widget.done
        ? const Color(0xFF86EFAC)
        : widget.locked
        ? const Color(0xFFCBD5E1)
        : const Color(0xFFC5D0E0);
    final ink = widget.primary
        ? Colors.white
        : widget.signal || widget.alert
        ? const Color(0xFFEC5B27)
        : widget.done
        ? const Color(0xFF259F4A)
        : widget.locked
        ? const Color(0xFF94A3B8)
        : const Color(0xFF1758A6);
    final restShadow = widget.done || widget.locked || widget.alert ? 2.0 : 2.5;
    return GestureDetector(
      onTapDown: widget.onTap == null
          ? null
          : (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: widget.onTap == null
          ? null
          : (_) {
              setState(() => _down = false);
              widget.onTap!();
            },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        width: widget.wide ? double.infinity : null,
        transform: Matrix4.translationValues(0, _down ? 2 : 0, 0),
        padding: EdgeInsets.symmetric(
          horizontal: widget.compact ? 8 : 9,
          vertical: widget.wide ? 10 : (widget.compact ? 2 : 4),
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: edge, width: 2),
          boxShadow: [
            BoxShadow(
              color: shadow,
              offset: Offset(0, _down ? 0.5 : restShadow),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: widget.wide ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (widget.icon != null) ...[
              Icon(
                widget.icon,
                size: widget.iconSize,
                color: widget.iconColor ?? ink,
              ),
              const SizedBox(width: 5),
            ],
            Flexible(
              child: Text(
                widget.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily:
                      widget.labelFamily ??
                      (widget.compact ? 'Outfit' : 'Inter'),
                  fontSize:
                      widget.labelSize ??
                      (widget.wide
                          ? 12
                          : (widget.compact ? (widget.primary ? 9 : 10) : 11)),
                  fontWeight: widget.wide || widget.primary
                      ? FontWeight.w800
                      : FontWeight.w700,
                  color: ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class NeoDay extends StatelessWidget {
  const NeoDay({
    super.key,
    required this.label,
    required this.value,
    this.done = false,
    this.today = false,
    this.showLabel = true,
    this.icon,
    this.diameter = 26,
  });

  final String label;
  final String value;
  final bool done;
  final bool today;
  final bool showLabel;
  final IconData? icon;
  final double diameter;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      if (showLabel) ...[
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 9,
            fontWeight: today
                ? FontWeight.w800
                : (done ? FontWeight.w600 : FontWeight.w400),
            color: today
                ? const Color(0xFF1758A6)
                : (done ? const Color(0xFF5B6A70) : const Color(0xFF94A3B8)),
          ),
        ),
        const SizedBox(height: 2),
      ],
      Container(
        width: diameter,
        height: diameter,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: done || today ? const Color(0xFF1758A6) : Colors.white,
          shape: BoxShape.circle,
          border: Border.all(
            color: done || today
                ? const Color(0xFF1758A6)
                : const Color(0xFFE5EAF2),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: done || today
                  ? const Color(0xFF0A3A6E)
                  : const Color(0xFFC5D0E0),
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: done
            ? const Icon(Icons.check, size: 13, color: Colors.white)
            : icon != null
            ? Icon(icon, size: 12, color: const Color(0xFF94A3B8))
            : Text(
                value,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: today ? Colors.white : const Color(0xFF94A3B8),
                ),
              ),
      ),
    ],
  );
}

class NeoProgress extends StatelessWidget {
  const NeoProgress({super.key, required this.value});

  final double value;

  @override
  Widget build(BuildContext context) => Container(
    height: 9,
    decoration: BoxDecoration(
      color: const Color(0xFFE8EEF6),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: const Color(0xFFE5EAF2), width: 2),
      boxShadow: const [
        BoxShadow(color: Color(0xFFC5D0E0), offset: Offset(0, 2)),
      ],
    ),
    alignment: Alignment.centerLeft,
    child: TweenAnimationBuilder<double>(
      tween: Tween(end: value.clamp(0, 1)),
      duration: const Duration(milliseconds: 600),
      curve: const Cubic(0.34, 1.56, 0.64, 1),
      builder: (context, widthFactor, _) {
        if (widthFactor <= 0) return const SizedBox.shrink();
        return FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: widthFactor.clamp(0.001, 1),
          heightFactor: 1,
          child: const DecoratedBox(
            decoration: BoxDecoration(
              color: Color(0xFF1758A6),
              borderRadius: BorderRadius.all(Radius.circular(999)),
              boxShadow: [
                BoxShadow(color: Color(0xFF0A3A6E), offset: Offset(0, 2)),
              ],
            ),
          ),
        );
      },
    ),
  );
}

class NeoPrimaryChip extends StatefulWidget {
  const NeoPrimaryChip({
    super.key,
    required this.label,
    required this.onTap,
    this.icon = Icons.download,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  State<NeoPrimaryChip> createState() => _NeoPrimaryChipState();
}

class _NeoPrimaryChipState extends State<NeoPrimaryChip> {
  var _down = false;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTapDown: (_) => setState(() => _down = true),
    onTapCancel: () => setState(() => _down = false),
    onTapUp: (_) {
      setState(() => _down = false);
      widget.onTap();
    },
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 80),
      transform: Matrix4.translationValues(0, _down ? 1.5 : 0, 0),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF1758A6),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF073D77),
            offset: Offset(0, _down ? 0.5 : 2.5),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(widget.icon, size: 13, color: Colors.white),
          const SizedBox(width: 3),
          Text(
            widget.label,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontWeight: FontWeight.w700,
              fontSize: 10,
              color: Colors.white,
            ),
          ),
        ],
      ),
    ),
  );
}

class LedgeButton extends StatefulWidget {
  const LedgeButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color = const Color(0xFFEC5B27),
    this.ledge = const Color(0xFFB23B10),
    this.expand = false,
    this.compact = false,
  });

  final String label;
  final IconData? icon;
  final Color color;
  final Color ledge;
  final bool expand;
  final bool compact;
  final VoidCallback onPressed;

  @override
  State<LedgeButton> createState() => _LedgeButtonState();
}

class _LedgeButtonState extends State<LedgeButton> {
  var _down = false;

  @override
  Widget build(BuildContext context) {
    final sink = _down ? 3.0 : 0.0;
    final shadow = _down ? 0.5 : 3.5;
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) {
        setState(() => _down = false);
        widget.onPressed();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        width: widget.expand ? double.infinity : null,
        transform: Matrix4.translationValues(0, sink, 0),
        padding: EdgeInsets.symmetric(
          horizontal: widget.compact ? 8 : 14,
          vertical: widget.compact ? 4 : 10,
        ),
        decoration: BoxDecoration(
          color: widget.color,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.25),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(color: widget.ledge, offset: Offset(0, shadow)),
          ],
        ),
        child: Row(
          mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (widget.icon != null) ...[
              Icon(
                widget.icon,
                color: Colors.white,
                size: widget.compact ? 14 : 16,
              ),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: Text(
                widget.label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontWeight: FontWeight.w800,
                  fontSize: widget.compact ? 10 : 11,
                  letterSpacing: 0.44,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class WhatsAppButton extends StatefulWidget {
  const WhatsAppButton({
    super.key,
    required this.onPressed,
    this.compact = false,
  });

  final VoidCallback onPressed;
  final bool compact;

  @override
  State<WhatsAppButton> createState() => _WhatsAppButtonState();
}

class _WhatsAppButtonState extends State<WhatsAppButton> {
  var _down = false;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTapDown: (_) => setState(() => _down = true),
    onTapCancel: () => setState(() => _down = false),
    onTapUp: (_) {
      setState(() => _down = false);
      widget.onPressed();
    },
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 80),
      transform: Matrix4.translationValues(0, _down ? 2.5 : 0, 0),
      padding: EdgeInsets.symmetric(
        horizontal: widget.compact ? 10 : 12,
        vertical: widget.compact ? 5 : 6,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF25D366),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.25),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1B8A44),
            offset: Offset(0, _down ? 0.5 : 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.chat_bubble,
            color: Colors.white,
            size: widget.compact ? 12 : 13,
          ),
          const SizedBox(width: 5),
          Text(
            'WhatsApp',
            style: TextStyle(
              fontFamily: 'Outfit',
              fontWeight: FontWeight.w800,
              fontSize: widget.compact ? 10 : 11,
              letterSpacing: 0.3,
              color: Colors.white,
            ),
          ),
        ],
      ),
    ),
  );
}

/// Barre de progression « bar3d » (piste inset + fill 3D) style maquette neo.
class NeoBar3DTrack extends StatelessWidget {
  const NeoBar3DTrack({
    super.key,
    required this.progress,
    required this.color,
    this.height = 12,
  });

  final double progress;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final clamped = progress.clamp(0.0, 1.0);
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFFEEF2F7),
        borderRadius: BorderRadius.circular(999),
        boxShadow: const [
          BoxShadow(color: Color(0x14000000), offset: Offset(0, 2)),
          BoxShadow(color: Color(0xFFC5D0E0), offset: Offset(0, 2)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.center,
                  colors: [
                    Colors.black.withValues(alpha: 0.06),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: clamped <= 0 ? 0.001 : clamped,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color.lerp(color, Colors.white, 0.12)!, color],
                    ),
                  ),
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      height: 3,
                      color: Colors.black.withValues(alpha: 0.18),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Colonne « col3d » pour graphiques analytiques style maquette neo.
class NeoCol3D extends StatelessWidget {
  const NeoCol3D({super.key, required this.height, required this.color});

  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final h = height.clamp(6.0, 999.0);
    return Container(
      height: h,
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(8),
          bottom: Radius.circular(3),
        ),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(color, Colors.white, 0.08)!, color],
        ),
        boxShadow: const [
          BoxShadow(color: Color(0x38102840), offset: Offset(0, 3)),
        ],
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(8),
          bottom: Radius.circular(3),
        ),
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.center,
          colors: [Colors.black.withValues(alpha: 0.14), Colors.transparent],
          stops: const [0, 0.35],
        ),
      ),
    );
  }
}
