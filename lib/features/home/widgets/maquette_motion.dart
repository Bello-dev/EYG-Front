import 'dart:math' as math;
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_symbols_icons/material_symbols_icons.dart';

import 'maquette_drawer.dart';

/// Explosion de particules (`launchScreenExplosion` — Demo.html).
abstract final class MaquetteBurst {
  static void launch(BuildContext context, Offset origin) {
    final overlay = Overlay.of(context);
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (ctx) => _BurstLayer(
        origin: origin,
        onDone: () {
          entry.remove();
        },
      ),
    );
    overlay.insert(entry);
  }
}

class _BurstLayer extends StatefulWidget {
  const _BurstLayer({required this.origin, required this.onDone});

  final Offset origin;
  final VoidCallback onDone;

  @override
  State<_BurstLayer> createState() => _BurstLayerState();
}

class _BurstParticle {
  _BurstParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.color,
    required this.rotation,
    required this.rotSpeed,
    required this.rect,
    required this.alpha,
  });

  double x;
  double y;
  double vx;
  double vy;
  final double size;
  final Color color;
  double alpha;
  double rotation;
  final double rotSpeed;
  final bool rect;
}

class _BurstLayerState extends State<_BurstLayer>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final _particles = <_BurstParticle>[];
  static const _colors = [
    Color(0xFF1758A6),
    Color(0xFF073D77),
    Color(0xFF60A5FA),
    Color(0xFFFFB804),
    Color(0xFFEC5B27),
    Color(0xFF259F4A),
    Color(0xFFFFFFFF),
  ];

  @override
  void initState() {
    super.initState();
    final rnd = math.Random();
    for (var i = 0; i < 65; i++) {
      final angle = rnd.nextDouble() * math.pi * 2;
      final speed = 4 + rnd.nextDouble() * 9.5;
      _particles.add(
        _BurstParticle(
          x: widget.origin.dx,
          y: widget.origin.dy,
          vx: math.cos(angle) * speed,
          vy: math.sin(angle) * speed - 2.5,
          size: 3 + rnd.nextDouble() * 5,
          color: _colors[rnd.nextInt(_colors.length)],
          rotation: rnd.nextDouble() * math.pi * 2,
          rotSpeed: (rnd.nextDouble() - 0.5) * 0.25,
          rect: rnd.nextDouble() > 0.4,
          alpha: 1,
        ),
      );
    }
    _ticker = createTicker(_tick)..start();
  }

  void _tick(Duration elapsed) {
    var alive = 0;
    for (final p in _particles) {
      p.x += p.vx;
      p.y += p.vy;
      p.vy += 0.28;
      p
        ..vx *= 0.98
        ..alpha -= 0.016
        ..rotation += p.rotSpeed;
      if (p.alpha > 0) alive++;
    }
    if (alive <= 0) {
      _ticker.stop();
      widget.onDone();
      return;
    }
    setState(() {});
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: CustomPaint(
      painter: _BurstPainter(_particles),
      size: MediaQuery.sizeOf(context),
    ),
  );
}

class _BurstPainter extends CustomPainter {
  _BurstPainter(this.particles);
  final List<_BurstParticle> particles;

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      if (p.alpha <= 0) continue;
      canvas
        ..save()
        ..translate(p.x, p.y)
        ..rotate(p.rotation);
      final paint = Paint()
        ..color = p.color.withValues(alpha: p.alpha.clamp(0, 1));
      if (p.rect) {
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset.zero,
            width: p.size,
            height: p.size * 0.8,
          ),
          paint,
        );
      } else {
        canvas.drawCircle(Offset.zero, p.size / 2, paint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _BurstPainter oldDelegate) => true;
}

/// Onde de choc (`shockwave-burst` — Demo.html).
void maquetteShockwave(BuildContext context, Offset origin) {
  final overlay = Overlay.of(context);
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => Stack(
      fit: StackFit.expand,
      children: [_Shockwave(origin: origin, onDone: () => entry.remove())],
    ),
  );
  overlay.insert(entry);
}

class _Shockwave extends StatefulWidget {
  const _Shockwave({required this.origin, required this.onDone});

  final Offset origin;
  final VoidCallback onDone;

  @override
  State<_Shockwave> createState() => _ShockwaveState();
}

class _ShockwaveState extends State<_Shockwave>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  )..forward().whenComplete(widget.onDone);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, _) {
      final t = Curves.easeOut.transform(_c.value);
      return Positioned(
        left: widget.origin.dx - 10,
        top: widget.origin.dy - 10,
        child: IgnorePointer(
          child: Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: const Color(0xFF60A5FA).withValues(alpha: 1 - t),
                width: 3 - t * 2,
              ),
            ),
            transform: Matrix4.identity()
              ..scaleByDouble(0.8 + t * 7.2, 0.8 + t * 7.2, 1, 1),
          ),
        ),
      );
    },
  );
}

/// Tiroir leçon (`#lesson-drawer` — Demo.html).
Future<void> showMaquetteLessonDrawer(
  BuildContext context, {
  required String moduleLabel,
  required String title,
  required String subtitle,
  required VoidCallback onOpenLesson,
  Future<bool> Function()? onValidateLesson,
  int germsReward = 25,
  int durationSeconds = 300,
}) => showMaquetteDrawer<void>(
  context,
  builder: (ctx) => _LessonDrawerBody(
    moduleLabel: moduleLabel,
    title: title,
    subtitle: subtitle,
    durationSeconds: durationSeconds,
    germsReward: germsReward,
    onOpenLesson: () {
      Navigator.of(ctx).pop();
      onOpenLesson();
    },
    onValidateLesson: onValidateLesson == null
        ? null
        : () async {
            final ok = await onValidateLesson();
            if (ok && ctx.mounted) Navigator.of(ctx).pop();
            return ok;
          },
  ),
);

class _LessonDrawerBody extends StatefulWidget {
  const _LessonDrawerBody({
    required this.moduleLabel,
    required this.title,
    required this.subtitle,
    required this.durationSeconds,
    required this.onOpenLesson,
    this.onValidateLesson,
    this.germsReward = 25,
  });

  final String moduleLabel;
  final String title;
  final String subtitle;
  final int durationSeconds;
  final VoidCallback onOpenLesson;
  final Future<bool> Function()? onValidateLesson;
  final int germsReward;

  @override
  State<_LessonDrawerBody> createState() => _LessonDrawerBodyState();
}

class _LessonDrawerBodyState extends State<_LessonDrawerBody>
    with SingleTickerProviderStateMixin {
  var _validating = false;
  late final AnimationController _bars;

  @override
  void initState() {
    super.initState();
    _bars = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _bars.dispose();
    super.dispose();
  }

  String get _timer {
    final m = (widget.durationSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (widget.durationSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _validate() async {
    final validate = widget.onValidateLesson;
    if (validate == null || _validating) return;
    setState(() => _validating = true);
    try {
      await validate();
    } finally {
      if (mounted) setState(() => _validating = false);
    }
  }

  @override
  Widget build(BuildContext context) => MaquetteDrawerCard(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const MaquetteDrawerHandle(),
        Row(
          children: [
            Expanded(
              child: Text(
                widget.moduleLabel.toUpperCase(),
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                  color: Color(0xFF1758A6),
                ),
              ),
            ),
            const MaquetteDrawerIconClose(),
          ],
        ),
        Text(
          widget.title,
          style: const TextStyle(
            fontFamily: 'Outfit',
            fontWeight: FontWeight.w800,
            fontSize: 16,
            height: 1.25,
            color: Color(0xFF0A2540),
          ),
        ),
        Text(
          widget.subtitle,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 12,
            height: 1.4,
            color: Color(0xFF5B6A70),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE5EAF2), width: 2),
          ),
          child: Row(
            children: [
              GestureDetector(
                onTap: widget.onOpenLesson,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1758A6),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: const Color(0xFFE5EAF2),
                      width: 2,
                    ),
                  ),
                  child: const Icon(
                    Symbols.play_arrow,
                    color: Colors.white,
                    size: 22,
                    fill: 1,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(child: _AudioBars(animation: _bars)),
              if (widget.durationSeconds > 0)
                Text(
                  _timer,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF5B6A70),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _MaquetteDrawerCta(
          label: widget.onValidateLesson != null
              ? (_validating
                    ? context.tr('home.lesson_validating')
                    : (widget.germsReward > 0
                          ? context.tr(
                              'home.lesson_validate_reward',
                              namedArgs: {'reward': '${widget.germsReward}'},
                            )
                          : context.tr('home.lesson_validate')))
              : context.tr('home.lesson_open'),
          icon: widget.onValidateLesson != null
              ? Icons.verified
              : Icons.play_arrow,
          onPressed: _validating
              ? null
              : (widget.onValidateLesson != null
                    ? _validate
                    : widget.onOpenLesson),
        ),
        if (widget.onValidateLesson != null) ...[
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: widget.onOpenLesson,
              child: Text(context.tr('home.lesson_open_full_content')),
            ),
          ),
        ],
      ],
    ),
  );
}

class _AudioBars extends StatelessWidget {
  const _AudioBars({required this.animation});

  final Animation<double> animation;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: animation,
    builder: (context, _) {
      final t = animation.value;
      double h(int i) {
        final phase = (t + i * 0.15) % 1;
        return 8 + 12 * math.sin(phase * math.pi * 2).abs();
      }

      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _bar(h(0), const Color(0xFF1758A6)),
          _bar(h(1), const Color(0xFF1758A6)),
          _bar(h(2), const Color(0xFF1758A6)),
          _bar(h(3), const Color(0xFF1758A6)),
          _bar(6, const Color(0xFFCBD5E1)),
          _bar(10, const Color(0xFFCBD5E1)),
        ],
      );
    },
  );

  Widget _bar(double height, Color color) => Container(
    width: 4,
    height: height,
    margin: const EdgeInsets.symmetric(horizontal: 2),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(999),
    ),
  );
}

class _MaquetteDrawerCta extends StatelessWidget {
  const _MaquetteDrawerCta({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: onPressed == null ? 0.65 : 1,
    child: GestureDetector(
      onTap: onPressed,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF1758A6),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.25),
            width: 1.5,
          ),
          boxShadow: const [
            BoxShadow(color: Color(0xFF0A3A6E), offset: Offset(0, 3.5)),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 17),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Outfit',
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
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

/// Séquence `triggerCinematicStart()` — squash → surge → shockwave + burst → callback.
Future<void> runMaquetteContinueCinematic(
  BuildContext context, {
  required Rect buttonRect,
  required VoidCallback onComplete,
}) async {
  await Future<void>.delayed(const Duration(milliseconds: 380));
  if (!context.mounted) return;
  final center = buttonRect.center;
  maquetteShockwave(context, center);
  MaquetteBurst.launch(context, center);
  await Future<void>.delayed(const Duration(milliseconds: 450));
  if (!context.mounted) return;
  onComplete();
}
