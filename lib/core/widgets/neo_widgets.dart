import 'package:flutter/material.dart';

/// 3D cards, pressable chips and the Duolingo-style motions from the demo.
class NeoCard extends StatelessWidget {
  const NeoCard({
    super.key,
    required this.child,
    this.color = Colors.white,
    this.edge = const Color(0xFFE5EAF2),
    this.ledge = const Color(0xFFC5D0E0),
  });

  final Widget child;
  final Color color;
  final Color edge;
  final Color ledge;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: edge, width: 2),
        boxShadow: [BoxShadow(color: ledge, offset: const Offset(0, 4))],
      ),
      child: child,
    );
  }
}

class NeoButton extends StatefulWidget {
  const NeoButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.hopping = false,
    this.color = const Color(0xFF1758A6),
    this.ledge = const Color(0xFF0A3A6E),
  });

  final String label;
  final VoidCallback? onPressed;
  final bool hopping;
  final Color color;
  final Color ledge;

  @override
  State<NeoButton> createState() => _NeoButtonState();
}

class _NeoButtonState extends State<NeoButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final button = GestureDetector(
      onTapDown: widget.onPressed == null ? null : (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: widget.onPressed == null
          ? null
          : (_) {
              setState(() => _down = false);
              widget.onPressed!();
            },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        transform: Matrix4.translationValues(0, _down ? 3 : 0, 0),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: widget.color,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.25), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: widget.ledge,
              offset: Offset(0, _down ? 0.5 : 3.5),
            ),
          ],
        ),
        child: Text(
          widget.label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.4,
          ),
        ),
      ),
    );
    if (!widget.hopping || widget.onPressed == null) return button;
    return _StartBurst(child: button);
  }
}

class _StartBurst extends StatefulWidget {
  const _StartBurst({required this.child});
  final Widget child;

  @override
  State<_StartBurst> createState() => _StartBurstState();
}

class _StartBurstState extends State<_StartBurst> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        var dy = 0.0;
        var ring = 0.0;
        if (t > 0.70 && t < 0.94) {
          final local = (t - 0.70) / 0.24;
          dy = -6 * (1 - (local * 2 - 1).abs());
          ring = local;
        }
        return Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            if (ring > 0)
              Transform.scale(
                scale: 0.8 + ring * 2.4,
                child: Container(
                  width: 72,
                  height: 36,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: const Color(0xFF60A5FA).withValues(alpha: 1 - ring),
                      width: 3 - ring * 2,
                    ),
                  ),
                ),
              ),
            Transform.translate(offset: Offset(0, dy), child: child),
          ],
        );
      },
      child: widget.child,
    );
  }
}

class StreakFlame extends StatefulWidget {
  const StreakFlame({super.key, required this.days});

  final int days;

  @override
  State<StreakFlame> createState() => _StreakFlameState();
}

class _StreakFlameState extends State<StreakFlame> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final scale = 1 + (_controller.value * 0.08);
        return Transform.scale(scale: scale, child: child);
      },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.local_fire_department, color: Color(0xFFEC5B27)),
          const SizedBox(width: 4),
          Text(
            '${widget.days}',
            style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF0A2540)),
          ),
        ],
      ),
    );
  }
}

class GreetingWave extends StatefulWidget {
  const GreetingWave({super.key, required this.name});

  final String name;

  @override
  State<GreetingWave> createState() => _GreetingWaveState();
}

class _GreetingWaveState extends State<GreetingWave> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Transform.rotate(
          angle: (_controller.value - 0.5) * 0.08,
          child: child,
        );
      },
      child: Text(
        widget.name,
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: Color(0xFF073D77),
        ),
      ),
    );
  }
}
