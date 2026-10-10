import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/di/current_user_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/profile_avatar.dart';
import '../../notifications/providers/notification_provider.dart';

/// Cartes, pastilles, jours, barre et bouton Continuer de l’accueil.
class DemoCard extends StatelessWidget {
  const DemoCard({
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
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: gradient == null ? Colors.white : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 2),
        boxShadow: const [BoxShadow(color: Color(0xFFC5D0E0), offset: Offset(0, 4))],
      ),
      child: child,
    );
  }
}

class DemoChip extends StatefulWidget {
  const DemoChip({
    super.key,
    required this.label,
    this.icon,
    this.done = false,
    this.locked = false,
    this.alert = false,
    this.signal = false,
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
  final bool wide;
  final bool compact;
  final double iconSize;
  final VoidCallback? onTap;

  @override
  State<DemoChip> createState() => _DemoChipState();
}

class _DemoChipState extends State<DemoChip> {
  var _down = false;

  @override
  Widget build(BuildContext context) {
    final bg = widget.signal || widget.alert
        ? const Color(0xFFFFF7ED)
        : widget.done
        ? const Color(0xFFF0FDF4)
        : widget.locked
        ? const Color(0xFFF8FAFC)
        : Colors.white;
    final edge = widget.signal
        ? const Color(0xFFFED7AA)
        : widget.alert
        ? const Color(0xFFFFEDD5)
        : widget.done
        ? const Color(0xFFBBF7D0)
        : widget.locked
        ? const Color(0xFFE2E8F0)
        : const Color(0xFFE5EAF2);
    final shadow = widget.signal
        ? const Color(0xFFC5D0E0)
        : widget.alert
        ? const Color(0xFFFED7AA)
        : widget.done
        ? const Color(0xFF86EFAC)
        : widget.locked
        ? const Color(0xFFCBD5E1)
        : const Color(0xFFC5D0E0);
    final ink = widget.signal || widget.alert
        ? const Color(0xFFEC5B27)
        : widget.done
        ? const Color(0xFF259F4A)
        : widget.locked
        ? const Color(0xFF94A3B8)
        : const Color(0xFF0A2540);
    final restShadow = widget.done || widget.locked || widget.alert ? 2.0 : 2.5;
    return GestureDetector(
      onTapDown: widget.onTap == null ? null : (_) => setState(() => _down = true),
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
          boxShadow: [BoxShadow(color: shadow, offset: Offset(0, _down ? 0.5 : restShadow))],
        ),
        child: Row(
          mainAxisSize: widget.wide ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (widget.icon != null) ...[
              Icon(widget.icon, size: widget.iconSize, color: widget.iconColor ?? ink),
              const SizedBox(width: 5),
            ],
            Flexible(
              child: Text(
                widget.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: widget.labelFamily ?? (widget.compact ? 'Outfit' : 'Inter'),
                  fontSize: widget.labelSize ?? (widget.wide ? 12 : (widget.compact ? 10 : 11)),
                  fontWeight: widget.wide ? FontWeight.w800 : FontWeight.w700,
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

class DemoDay extends StatelessWidget {
  const DemoDay({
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
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (showLabel) ...[
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 9,
              fontWeight: today ? FontWeight.w800 : (done ? FontWeight.w600 : FontWeight.w400),
              color: today ? const Color(0xFF1758A6) : (done ? const Color(0xFF5B6A70) : const Color(0xFF94A3B8)),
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
            border: Border.all(color: done || today ? const Color(0xFF1758A6) : const Color(0xFFE5EAF2), width: 2),
            boxShadow: [
              BoxShadow(
                color: done || today ? const Color(0xFF0A3A6E) : const Color(0xFFC5D0E0),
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
}

class DemoProgress extends StatelessWidget {
  const DemoProgress({super.key, required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 9,
      decoration: BoxDecoration(
        color: const Color(0xFFE8EEF6),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFFE5EAF2), width: 2),
        boxShadow: const [BoxShadow(color: Color(0xFFC5D0E0), offset: Offset(0, 2))],
      ),
      alignment: Alignment.centerLeft,
      child: value <= 0
          ? const SizedBox.shrink()
          : FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: value.clamp(0.001, 1),
        heightFactor: 1,
        child: const DecoratedBox(
          decoration: BoxDecoration(
            color: Color(0xFF1758A6),
            borderRadius: BorderRadius.all(Radius.circular(999)),
            boxShadow: [BoxShadow(color: Color(0xFF0A3A6E), offset: Offset(0, 2))],
          ),
        ),
      ),
    );
  }
}

class StreakFlameMark extends StatefulWidget {
  const StreakFlameMark({super.key});

  @override
  State<StreakFlameMark> createState() => _StreakFlameMarkState();
}

class _StreakFlameMarkState extends State<StreakFlameMark> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker((elapsed) => setState(() => _elapsed = elapsed))..start();
  Duration _elapsed = Duration.zero;

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE5EAF2), width: 2),
        boxShadow: const [BoxShadow(color: Color(0xFFC5D0E0), offset: Offset(0, 2.5))],
      ),
      child: SizedBox(
        width: 24,
        height: 30,
        child: CustomPaint(painter: _FlamePainter(_elapsed.inMilliseconds)),
      ),
    );
  }
}

class _FlamePainter extends CustomPainter {
  _FlamePainter(this.ms);
  final int ms;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 32, size.height / 40);
    final glow = _wave(ms, 1200);
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF60A5FA).withValues(alpha: 0.65 * (0.55 + 0.45 * glow)),
          const Color(0xFF1758A6).withValues(alpha: 0.3 * (0.55 + 0.45 * glow)),
          const Color(0x001758A6),
        ],
        stops: const [0, 0.5, 0.75],
      ).createShader(Rect.fromCircle(center: const Offset(16, 36), radius: 9 * (0.85 + 0.5 * glow)));
    canvas.drawCircle(const Offset(16, 36), 9 * (0.85 + 0.5 * glow), glowPaint);
    _ember(canvas, 0.48, 0.40, 1400, 0, const Color(0xFF93C5FD), 2.5, -5, -18, 0.2);
    _ember(canvas, 0.54, 0.45, 1100, 400, const Color(0xFFDBEAFE), 2, 6, -20, 0.2);
    _ember(canvas, 0.44, 0.50, 1300, 700, const Color(0xFF60A5FA), 2.5, -2, -22, 0.1);

    canvas.save();
    final wiggle = _loop(ms, 1400);
    final angle = _stops(wiggle, [0, 0.25, 0.5, 0.75, 1], [0, -2.5, 2, -1.5, 0]) * math.pi / 180;
    final wiggleX = _stops(wiggle, [0, 0.25, 0.5, 0.75, 1], [1, 1.02, 0.98, 1.03, 1]);
    final wiggleY = _stops(wiggle, [0, 0.25, 0.5, 0.75, 1], [1, 1.05, 1.02, 1.04, 1]);
    canvas.translate(16, 20);
    canvas.rotate(angle);
    canvas.scale(wiggleX, wiggleY);
    canvas.translate(-16, -20);
    _layer(
      canvas,
      _outer,
      const [Color(0xFF073D77), Color(0xFF1758A6), Color(0xFF2563EB)],
      const [0, 0.45, 1],
      const Offset(16, 36),
      _wave(ms, 1100),
      [1, 1.04, 0.97, 1.05],
      [1, 1.08, 1.02, 1.1],
      [0, -2, 2.5, -1.5],
      [0, 0, 0, 0],
      [1, 1, 1, 1],
    );
    _layer(
      canvas,
      _mid,
      const [Color(0xFF1E40AF), Color(0xFF3B82F6), Color(0xFF93C5FD)],
      const [0, 0.5, 1],
      const Offset(16, 34),
      _wave(ms, 850),
      [1, 1.12, 0.92],
      [1, 1.2, 1.08],
      [0, 3, -3],
      [0, -1.5, -2.5],
      [0.92, 1, 0.95],
      stops: const [0, 0.5, 1],
    );
    _layer(
      canvas,
      _core,
      const [Color(0xFF60A5FA), Color(0xFFBFDBFE), Color(0xFFFFFFFF)],
      const [0, 0.7, 1],
      const Offset(16, 30),
      _wave(ms, 650),
      [0.9, 1.2, 0.95],
      [0.9, 1.35, 1.15],
      [0, 0, 0],
      [0, -1, -2],
      [0.85, 1, 0.9],
      stops: const [0, 0.5, 1],
    );
    canvas.restore();
  }

  void _ember(Canvas canvas, double left, double top, int period, int delay, Color color, double size, double dx, double dy, double endScale) {
    final t = _loop(ms, period, delay);
    final x = 32 * left + dx * t;
    final y = 40 * top + dy * t;
    canvas.drawCircle(
      Offset(x, y),
      size / 2 * (1 - (1 - endScale) * t),
      Paint()..color = color.withValues(alpha: (1 - t).clamp(0, 1)),
    );
  }

  void _layer(
    Canvas canvas,
    Path path,
    List<Color> colors,
    List<double> colorStops,
    Offset origin,
    double t,
    List<double> scaleX,
    List<double> scaleY,
    List<double> skew,
    List<double> ty,
    List<double> opacity, {
    List<double> stops = const [0, 0.33, 0.66, 1],
  }) {
    final bounds = path.getBounds();
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: colors,
        stops: colorStops,
      ).createShader(bounds);
    canvas.save();
    canvas.translate(origin.dx, origin.dy + _stops(t, stops, ty));
    canvas.transform(Matrix4.skewX(_stops(t, stops, skew) * math.pi / 180).storage);
    canvas.scale(_stops(t, stops, scaleX), _stops(t, stops, scaleY));
    canvas.translate(-origin.dx, -origin.dy);
    canvas.saveLayer(bounds.inflate(8), Paint()..color = Colors.white.withValues(alpha: _stops(t, stops, opacity)));
    canvas.drawPath(path, paint);
    canvas.restore();
    canvas.restore();
  }

  Path get _outer => Path()
    ..moveTo(16, 2)
    ..cubicTo(11.5, 9, 6, 14, 6, 24.5)
    ..cubicTo(6, 31.5, 10.5, 37, 16, 38.5)
    ..cubicTo(21.5, 37, 26, 31.5, 26, 24.5)
    ..cubicTo(26, 14, 20.5, 9, 16, 2)
    ..close();

  Path get _mid => Path()
    ..moveTo(16, 9.5)
    ..cubicTo(13, 14.5, 9.5, 18, 9.5, 25)
    ..cubicTo(9.5, 30, 12.5, 34, 16, 35)
    ..cubicTo(19.5, 34, 22.5, 30, 22.5, 25)
    ..cubicTo(22.5, 18, 19, 14.5, 16, 9.5)
    ..close();

  Path get _core => Path()
    ..moveTo(16, 18)
    ..cubicTo(14.5, 21, 12.8, 23, 12.8, 26.8)
    ..cubicTo(12.8, 29.5, 14.2, 31.8, 16, 32.2)
    ..cubicTo(17.8, 31.8, 19.2, 29.5, 19.2, 26.8)
    ..cubicTo(19.2, 23, 17.5, 21, 16, 18)
    ..close();

  @override
  bool shouldRepaint(covariant _FlamePainter oldDelegate) => oldDelegate.ms != ms;
}

double _loop(int ms, int period, [int delay = 0]) {
  final shifted = ms - delay;
  if (shifted <= 0) return 0;
  return (shifted % period) / period;
}

double _wave(int ms, int period) {
  final x = (ms % (period * 2)) / period;
  return x <= 1 ? x.toDouble() : (2 - x).toDouble();
}

double _stops(double t, List<double> stops, List<double> values) {
  if (t <= stops.first) return values.first;
  for (var i = 1; i < stops.length; i++) {
    if (t <= stops[i]) {
      final span = stops[i] - stops[i - 1];
      final local = span == 0 ? 0.0 : (t - stops[i - 1]) / span;
      final eased = local * local * (3 - 2 * local);
      return values[i - 1] + (values[i] - values[i - 1]) * eased;
    }
  }
  return values.last;
}

class ContinueButton extends StatefulWidget {
  const ContinueButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  State<ContinueButton> createState() => _ContinueButtonState();
}

class _ContinueButtonState extends State<ContinueButton> with TickerProviderStateMixin {
  late final AnimationController _hop = AnimationController(vsync: this, duration: const Duration(milliseconds: 2800))..repeat();
  late final AnimationController _burst = AnimationController(vsync: this, duration: const Duration(milliseconds: 650));

  @override
  void dispose() {
    _hop.dispose();
    _burst.dispose();
    super.dispose();
  }

  void _press() {
    _burst.forward(from: 0);
    widget.onPressed();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_hop, _burst]),
      builder: (context, child) {
        final pose = _pose(_hop.value);
        final ring = _burst.value;
        return Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            if (_burst.isAnimating)
              Transform.scale(
                scale: 0.8 + ring * 7.2,
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFF60A5FA).withValues(alpha: 1 - ring), width: 3 - ring * 2),
                  ),
                ),
              ),
            Transform.translate(
              offset: Offset(0, pose.dy),
              child: Transform.scale(
                scale: pose.scale,
                child: _ContinueFace(shadow: pose.shadow, onTap: _press),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ContinueFace extends StatelessWidget {
  const _ContinueFace({required this.shadow, required this.onTap});

  final double shadow;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        children: [
          Positioned.fill(
            top: shadow,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xFF0A3A6E),
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.only(bottom: shadow),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFF1758A6),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withValues(alpha: 0.25), width: 1.5),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.play_arrow, color: Colors.white, size: 13),
                  SizedBox(width: 4),
                  Text(
                    'CONTINUER',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontWeight: FontWeight.w800,
                      fontSize: 11,
                      letterSpacing: 0.44,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Hop {
  const _Hop(this.dy, this.scale, this.shadow);
  final double dy;
  final double scale;
  final double shadow;
}

class DemoHomeHeader extends StatefulWidget {
  const DemoHomeHeader({super.key, required this.name, required this.badge, this.offlineReady = false});

  final String name;
  final String badge;
  final bool offlineReady;

  @override
  State<DemoHomeHeader> createState() => _DemoHomeHeaderState();
}

class _DemoHomeHeaderState extends State<DemoHomeHeader> with SingleTickerProviderStateMixin {
  late final AnimationController _wave = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat();

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    const weekdays = ['lundi', 'mardi', 'mercredi', 'jeudi', 'vendredi', 'samedi', 'dimanche'];
    const months = ['janvier', 'février', 'mars', 'avril', 'mai', 'juin', 'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre'];
    final label = '${_capital(weekdays[now.weekday - 1])} ${now.day} ${_capital(months[now.month - 1])}';
    final week = _isoWeek(now);
    final hello = widget.name.trim().isEmpty ? 'Bonjour' : 'Bonjour ${widget.name.trim()}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      hello,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w800, fontSize: 21, letterSpacing: -0.4, color: Color(0xFF0A2540), height: 1.15),
                    ),
                  ),
                  const SizedBox(width: 6),
                  AnimatedBuilder(
                    animation: _wave,
                    builder: (context, child) {
                      final turn = _stops(_wave.value, const [0, 0.15, 0.30, 0.45, 0.60, 0.75, 0.85, 1], const [0, 18, -8, 14, -4, 8, 0, 0]) * math.pi / 180;
                      return Transform.rotate(alignment: const Alignment(0.5, 0.5), angle: turn, child: child);
                    },
                    child: SvgPicture.string(_greetingHand, width: 24, height: 24),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFBFDBFE), width: 1.5),
                boxShadow: const [BoxShadow(color: Color(0xFFBFDBFE), offset: Offset(0, 2))],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircleAvatar(radius: 3, backgroundColor: Color(0xFF259F4A)),
                  const SizedBox(width: 4),
                  Text(widget.badge, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Color(0xFF1758A6))),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Text('$label · Semaine $week', style: const TextStyle(fontFamily: 'Inter', fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF5B6A70))),
            if (widget.offlineReady) ...[
              const Spacer(),
              const Icon(Icons.cloud_done, size: 13, color: Color(0xFF259F4A)),
              const SizedBox(width: 2),
              const Text('Hors-ligne prêt', style: TextStyle(fontFamily: 'Inter', fontSize: 9.5, fontWeight: FontWeight.w800, color: Color(0xFF259F4A))),
            ],
          ],
        ),
      ],
    );
  }
}

String _capital(String value) => value.isEmpty ? value : '${value[0].toUpperCase()}${value.substring(1)}';

int _isoWeek(DateTime date) {
  final thursday = date.add(Duration(days: DateTime.thursday - date.weekday));
  final first = DateTime(thursday.year, 1, 1);
  return 1 + (thursday.difference(first).inDays / 7).floor();
}

_Hop _pose(double t) {
  const stops = [0.0, 0.65, 0.70, 0.76, 0.82, 0.88, 0.94, 1.0];
  return _Hop(
    _stops(t, stops, const [0, 0, 1, -4, 0.5, -1.5, 0, 0]),
    _stops(t, stops, const [1, 1, 0.98, 1.03, 0.99, 1.01, 1, 1]),
    _stops(t, stops, const [3.5, 3.5, 2, 6, 2.5, 4.5, 3.5, 3.5]),
  );
}

const _greetingHand = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#EC5B27" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
<path d="M18 11V6a2 2 0 0 0-4 0v5"/>
<path d="M14 10V4a2 2 0 0 0-4 0v7"/>
<path d="M10 10.5V6a2 2 0 0 0-4 0v8"/>
<path d="M18 8a2 2 0 1 1 4 0v6a8 8 0 0 1-8 8h-2c-2.8 0-4.5-.9-5.7-2.4L3.4 16a2 2 0 0 1 3-2.6L8 15"/>
</svg>
''';

class HomeTopBar extends ConsumerWidget {
  const HomeTopBar({
    super.key,
    required this.onNotifications,
    required this.onProfile,
    this.germs,
    this.onGerms,
  });

  final int? germs;
  final VoidCallback onNotifications;
  final VoidCallback onProfile;
  final VoidCallback? onGerms;

  static const _avatarSize = 40.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider).valueOrNull;
    final unreadCount = ref.watch(notificationProvider).unreadCount;
    final width = MediaQuery.sizeOf(context).width;
    final logoWidth = width < 360 ? 96.0 : 118.0;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: const BoxDecoration(
        color: Color(0xFFF2F5FA),
        border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0), width: 2)),
      ),
      child: Row(
        children: [
          SizedBox(
            height: 28,
            width: logoWidth,
            child: SvgPicture.asset(
              'assets/images/omundu_logo_horizontal.svg',
              fit: BoxFit.contain,
              alignment: Alignment.centerLeft,
            ),
          ),
          const SizedBox(width: 8),
          if (germs != null) ...[
            Flexible(
              child: DemoChip(
                icon: Icons.eco,
                iconSize: 15,
                iconColor: const Color(0xFF259F4A),
                labelSize: 12,
                labelFamily: 'Outfit',
                label: '$germs Germs',
                onTap: onGerms,
              ),
            ),
            const SizedBox(width: 8),
          ] else
            const Spacer(),
          Stack(
            clipBehavior: Clip.none,
            children: [
              _IconNeo(
                icon: unreadCount > 0 ? Icons.notifications : Icons.notifications_none,
                onTap: onNotifications,
              ),
              if (unreadCount > 0)
                Positioned(
                  right: -2,
                  top: -2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.error,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white, width: 1.5),
                      boxShadow: const [BoxShadow(color: Color(0x66000000), offset: Offset(0, 1))],
                    ),
                    constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                    child: Text(
                      unreadCount > 9 ? '9+' : '$unreadCount',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w800, height: 1),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 8),
          DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF1758A6).withValues(alpha: 0.22), width: 2),
            ),
            child: ProfileAvatar(
              size: _avatarSize,
              photoUrl: user?.photoUrl,
              initials: ProfileAvatar.initialsForUser(user),
              onTap: onProfile,
              useGradientBackground: false,
            ),
          ),
        ],
      ),
    );
  }
}

class _IconNeo extends StatefulWidget {
  const _IconNeo({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  State<_IconNeo> createState() => _IconNeoState();
}

class _IconNeoState extends State<_IconNeo> {
  var _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) {
        setState(() => _down = false);
        widget.onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        width: 32,
        height: 32,
        transform: Matrix4.translationValues(0, _down ? 2 : 0, 0),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFE5EAF2), width: 2),
          boxShadow: [BoxShadow(color: const Color(0xFFC5D0E0), offset: Offset(0, _down ? 0.5 : 2.5))],
        ),
        child: Icon(widget.icon, size: 18, color: const Color(0xFF1758A6)),
      ),
    );
  }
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
  Widget build(BuildContext context) {
    return GestureDetector(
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
          border: Border.all(color: Colors.white.withValues(alpha: 0.2), width: 1.5),
          boxShadow: [BoxShadow(color: const Color(0xFF073D77), offset: Offset(0, _down ? 0.5 : 2.5))],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(widget.icon, size: 13, color: Colors.white),
            const SizedBox(width: 3),
            Text(
              widget.label,
              style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w700, fontSize: 10, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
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
  });

  final String label;
  final IconData? icon;
  final Color color;
  final Color ledge;
  final bool expand;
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
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: widget.color,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.25), width: 1.5),
          boxShadow: [BoxShadow(color: widget.ledge, offset: Offset(0, shadow))],
        ),
        child: Row(
          mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (widget.icon != null) ...[
              Icon(widget.icon, color: Colors.white, size: 16),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: Text(
                widget.label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w800, fontSize: 11, letterSpacing: 0.44, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class WhatsAppButton extends StatefulWidget {
  const WhatsAppButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  State<WhatsAppButton> createState() => _WhatsAppButtonState();
}

class _WhatsAppButtonState extends State<WhatsAppButton> {
  var _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) {
        setState(() => _down = false);
        widget.onPressed();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        transform: Matrix4.translationValues(0, _down ? 2.5 : 0, 0),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFF25D366),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: Colors.white.withValues(alpha: 0.25), width: 1.5),
          boxShadow: [BoxShadow(color: const Color(0xFF1B8A44), offset: Offset(0, _down ? 0.5 : 3))],
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.chat_bubble, color: Colors.white, size: 13),
            SizedBox(width: 5),
            Text('WhatsApp', style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w800, fontSize: 11, letterSpacing: 0.3, color: Colors.white)),
          ],
        ),
      ),
    );
  }
}

class HomeQuote extends StatelessWidget {
  const HomeQuote({super.key, required this.quote, this.caption});

  final String quote;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    return DemoCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Column(
        children: [
          Text(
            '« $quote »',
            textAlign: TextAlign.center,
            style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w600, fontStyle: FontStyle.italic, fontSize: 12, height: 1.45, color: Color(0xFF0A2540)),
          ),
          if ((caption ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              caption!.trim().toUpperCase(),
              textAlign: TextAlign.center,
              style: const TextStyle(fontFamily: 'Inter', fontSize: 9, letterSpacing: 0.6, fontWeight: FontWeight.w500, color: Color(0xFF5B6A70)),
            ),
          ],
        ],
      ),
    );
  }
}

/// Citation en bas de chaque accueil (données API ou repli système).
class HomeQuoteFooter extends StatelessWidget {
  const HomeQuoteFooter({super.key, this.quote, this.author});

  final String? quote;
  final String? author;

  @override
  Widget build(BuildContext context) {
    final resolvedQuote = (quote ?? '').trim().isNotEmpty ? quote!.trim() : tr('home.quote_of_the_day');
    final authorTrim = (author ?? '').trim();
    final caption = authorTrim.isNotEmpty ? authorTrim : tr('home.quote_for_mentors');
    return Column(
      children: [
        const SizedBox(height: 14),
        HomeQuote(quote: resolvedQuote, caption: caption),
      ],
    );
  }
}

class WeekBars extends StatelessWidget {
  const WeekBars({super.key, required this.totals});

  final List<int> totals;

  @override
  Widget build(BuildContext context) {
    final maxValue = totals.fold<int>(1, (max, value) => value > max ? value : max);
    return SizedBox(
      height: 72,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final total in totals)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Container(
                  height: 8 + 56 * (total / maxValue),
                  decoration: BoxDecoration(color: const Color(0xFF1758A6), borderRadius: BorderRadius.circular(6)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

Future<void> showGermsSheet(BuildContext context, {VoidCallback? onShop}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (context) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(99)))),
            const SizedBox(height: 12),
            const Text('Les Germs Omundu', style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w800, fontSize: 16, color: Color(0xFF0A2540))),
            const Text("Votre monnaie d'impact", style: TextStyle(fontFamily: 'Inter', fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF1758A6))),
            const SizedBox(height: 12),
            const Text('Comment en gagnez-vous ?', style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w800, fontSize: 12)),
            const SizedBox(height: 4),
            const Text(
              'Leçons quotidiennes, ouverture des coffres de module et rapports hebdomadaires validés.',
              style: TextStyle(fontFamily: 'Inter', fontSize: 11, color: Color(0xFF5B6A70), height: 1.4),
            ),
            const SizedBox(height: 10),
            const Text('Financement solidaire', style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w800, fontSize: 12)),
            const SizedBox(height: 4),
            const Text(
              "Grâce aux partenaires d'EYG, les points Germs accumulés débloquent des kits scolaires réels pour les bénéficiaires et des bourses d'urgence.",
              style: TextStyle(fontFamily: 'Inter', fontSize: 11, color: Color(0xFF5B6A70), height: 1.4),
            ),
            const SizedBox(height: 14),
            LedgeButton(label: 'FERMER', icon: Icons.check, color: const Color(0xFF1758A6), ledge: const Color(0xFF0A3A6E), expand: true, onPressed: () => Navigator.pop(context)),
            if (onShop != null) ...[
              const SizedBox(height: 8),
              Center(
                child: TextButton(onPressed: onShop, child: const Text('Voir la boutique')),
              ),
            ],
          ],
        ),
      );
    },
  );
}

Future<void> showJokerSheet(BuildContext context, {required bool available, required VoidCallback onUse}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (context) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(99)))),
            const SizedBox(height: 12),
            const Text('Bouclier de Série (Joker)', style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w800, fontSize: 16)),
            Text(
              available ? '1 joker actif pour ce mois' : 'Le joker de ce mois est déjà utilisé.',
              style: const TextStyle(fontFamily: 'Inter', fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF259F4A)),
            ),
            const SizedBox(height: 10),
            const Text(
              '1 joker gratuit par mois pour couvrir les coupures de réseau ou de téléphone au Cameroun sans briser la régularité.',
              style: TextStyle(fontFamily: 'Inter', fontSize: 12, color: Color(0xFF5B6A70), height: 1.4),
            ),
            const SizedBox(height: 14),
            if (available)
              LedgeButton(
                label: 'UTILISER LE JOKER',
                expand: true,
                color: const Color(0xFF1758A6),
                ledge: const Color(0xFF0A3A6E),
                onPressed: () {
                  Navigator.pop(context);
                  onUse();
                },
              )
            else
              LedgeButton(label: "J'AI COMPRIS", expand: true, color: const Color(0xFF1758A6), ledge: const Color(0xFF0A3A6E), onPressed: () => Navigator.pop(context)),
          ],
        ),
      );
    },
  );
}
