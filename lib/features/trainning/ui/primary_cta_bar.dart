import 'package:flutter/material.dart';

import '../../../core/neo/neo_tokens.dart';

/// Barre d’action du bas : bouton 3D à rebord (`btn-start-3d`).
class PrimaryCTABar extends StatefulWidget {
  const PrimaryCTABar({
    super.key,
    required this.label,
    required this.onPressed,
    this.enabled = true,
    this.leading,
    this.trailing,
    this.backgroundColor,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool enabled;
  final Widget? leading;
  final Widget? trailing;
  final Color? backgroundColor;

  @override
  State<PrimaryCTABar> createState() => _PrimaryCTABarState();
}

class _PrimaryCTABarState extends State<PrimaryCTABar> {
  var _down = false;

  bool get _active => widget.enabled && widget.onPressed != null;

  @override
  Widget build(BuildContext context) {
    final color = _active
        ? (widget.backgroundColor ?? NeoColors.primary)
        : const Color(0xFFCBD5E1);
    final ledge = _active ? NeoColors.ledgeBlue : const Color(0xFF94A3B8);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: NeoColors.edge, width: 2)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            if (widget.leading != null) ...[
              widget.leading!,
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Semantics(
                button: true,
                enabled: _active,
                label: widget.label,
                child: GestureDetector(
                  onTapDown: _active
                      ? (_) => setState(() => _down = true)
                      : null,
                  onTapCancel: () => setState(() => _down = false),
                  onTapUp: _active
                      ? (_) {
                          setState(() => _down = false);
                          widget.onPressed!();
                        }
                      : null,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 80),
                    transform: Matrix4.translationValues(0, _down ? 3 : 0, 0),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.25),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: ledge,
                          offset: Offset(0, _down ? 0.5 : 4),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            widget.label.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Outfit',
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                              letterSpacing: 0.5,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        widget.trailing ??
                            const Icon(
                              Icons.arrow_forward_rounded,
                              size: 18,
                              color: Colors.white,
                            ),
                      ],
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
