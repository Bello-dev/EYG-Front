import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../core/layout/responsive.dart';
import '../../../../core/neo/neo_shapes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../training_tokens.dart';

abstract class AudioModuleTheme {
  static const Color accent = AppColors.primary;
  static const Color accentDeep = AppColors.primaryDark;
  static const Color accentLight = AppColors.primaryLight;

  static LinearGradient studioGradient({double intensity = 1}) =>
      LinearGradient(
        colors: [
          accentDeep.withValues(alpha: 0.94 * intensity),
          accent.withValues(alpha: 0.88 * intensity),
          AppColors.purpleLight.withValues(alpha: 0.35 * intensity),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        stops: const [0, 0.55, 1],
      );
}

class AudioLessonPlayer extends StatefulWidget {
  const AudioLessonPlayer({
    required this.position,
    required this.duration,
    required this.isPlaying,
    required this.onSeek,
    required this.onPlayPause,
    required this.onRestart,
    super.key,
  });

  final Duration position;
  final Duration duration;
  final bool isPlaying;
  final ValueChanged<double> onSeek;
  final VoidCallback onPlayPause;
  final VoidCallback onRestart;

  @override
  State<AudioLessonPlayer> createState() => _AudioLessonPlayerState();
}

class _AudioLessonPlayerState extends State<AudioLessonPlayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    if (widget.isPlaying) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant AudioLessonPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying && !_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    } else if (!widget.isPlaying && _pulseController.isAnimating) {
      _pulseController
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  bool get _hasDuration => widget.duration.inMilliseconds > 0;

  double get _progress {
    if (!_hasDuration) return 0;
    return TrainingTokens.clamp01(
      widget.position.inMilliseconds / widget.duration.inMilliseconds,
    );
  }

  String _format(Duration value) {
    final totalSeconds = value.inSeconds;
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.surfaceDark : AppColors.surface;

    return SizedBox(
      width: double.infinity,
      child: DecoratedBox(
        decoration: TrainingTokens.editorialCardDecoration(
          backgroundColor: surface,
          borderColor: AudioModuleTheme.accent.withValues(alpha: 0.14),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(TrainingTokens.radiusCard),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: double.infinity,
                padding: EdgeInsets.fromLTRB(
                  context.pageHorizontalPadding,
                  28,
                  context.pageHorizontalPadding,
                  32,
                ),
                decoration: BoxDecoration(
                  gradient: AudioModuleTheme.studioGradient(),
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      right: -18,
                      top: -24,
                      child: Icon(
                        Icons.graphic_eq_rounded,
                        size: 120,
                        color: AppColors.white.withValues(alpha: 0.08),
                      ),
                    ),
                    Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: AppColors.white.withValues(alpha: 0.22),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.headphones_rounded,
                                color: AppColors.white,
                                size: 16,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                tr('training.module_type_audio_lesson'),
                                style: AppTextStyles.labelLarge.copyWith(
                                  color: AppColors.white,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 28),
                        _PlayOrb(
                          progress: _progress,
                          isPlaying: widget.isPlaying,
                          pulse: _pulseController,
                          onPlayPause: widget.onPlayPause,
                        ),
                        const SizedBox(height: 24),
                        _WaveformBars(
                          isPlaying: widget.isPlaying,
                          progress: _progress,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  context.pageHorizontalPadding,
                  24,
                  context.pageHorizontalPadding,
                  28,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 5,
                        thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 8,
                        ),
                        overlayShape: const RoundSliderOverlayShape(
                          overlayRadius: 18,
                        ),
                        activeTrackColor: AudioModuleTheme.accent,
                        inactiveTrackColor: AudioModuleTheme.accentLight
                            .withValues(alpha: 0.85),
                        thumbColor: AudioModuleTheme.accentDeep,
                        overlayColor: AudioModuleTheme.accent.withValues(
                          alpha: 0.14,
                        ),
                      ),
                      child: Slider(
                        value: _hasDuration
                            ? widget.position.inMilliseconds
                                  .clamp(0, widget.duration.inMilliseconds)
                                  .toDouble()
                            : 0,
                        max: _hasDuration
                            ? widget.duration.inMilliseconds.toDouble()
                            : 1,
                        onChanged: _hasDuration ? widget.onSeek : null,
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _format(widget.position),
                          style: AppTextStyles.labelMedium.copyWith(
                            color: AppColors.textSecondary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        Text(
                          _format(widget.duration),
                          style: AppTextStyles.labelMedium.copyWith(
                            color: AppColors.textSecondary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: widget.onPlayPause,
                            style: FilledButton.styleFrom(
                              backgroundColor: AudioModuleTheme.accentDeep,
                              foregroundColor: AppColors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: const NeoLedgeBorder(
                                ledgeColor: Color(0xFFB23B10),
                              ),
                            ),
                            icon: Icon(
                              widget.isPlaying
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                            ),
                            label: Text(
                              widget.isPlaying
                                  ? tr('training.module_pause')
                                  : tr('training.module_play'),
                              style: AppTextStyles.labelLarge.copyWith(
                                color: AppColors.white,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        OutlinedButton(
                          onPressed: widget.onRestart,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AudioModuleTheme.accentDeep,
                            side: BorderSide(
                              color: AudioModuleTheme.accent.withValues(
                                alpha: 0.35,
                              ),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            shape: const NeoLedgeBorder(
                              side: BorderSide(
                                color: Color(0xFFE5EAF2),
                                width: 2,
                              ),
                              depth: 3,
                            ),
                          ),
                          child: const Icon(Icons.restart_alt_rounded),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlayOrb extends StatelessWidget {
  const _PlayOrb({
    required this.progress,
    required this.isPlaying,
    required this.pulse,
    required this.onPlayPause,
  });

  final double progress;
  final bool isPlaying;
  final Animation<double> pulse;
  final VoidCallback onPlayPause;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: pulse,
    builder: (context, child) {
      final scale = isPlaying ? 1 + (pulse.value * 0.04) : 1.0;
      return Transform.scale(scale: scale, child: child);
    },
    child: SizedBox(
      width: 136,
      height: 136,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 136,
            height: 136,
            child: CircularProgressIndicator(
              value: progress > 0 ? progress : null,
              strokeWidth: 4,
              color: AppColors.white,
              backgroundColor: AppColors.white.withValues(alpha: 0.18),
            ),
          ),
          Material(
            color: AppColors.white,
            shape: const CircleBorder(),
            elevation: 8,
            shadowColor: AppColors.black.withValues(alpha: 0.22),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onPlayPause,
              child: SizedBox(
                width: 96,
                height: 96,
                child: Icon(
                  isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  size: 44,
                  color: AudioModuleTheme.accentDeep,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _WaveformBars extends StatelessWidget {
  const _WaveformBars({required this.isPlaying, required this.progress});

  final bool isPlaying;
  final double progress;

  @override
  Widget build(BuildContext context) {
    const barCount = 28;
    return SizedBox(
      height: 36,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(barCount, (index) {
          final phase = (index / barCount) * math.pi * 2;
          final base = 0.35 + (math.sin(phase) * 0.22).abs();
          final active = index / barCount <= progress;
          final height = isPlaying
              ? 8 + (base * 22 * (active ? 1 : 0.55))
              : 8 + (base * 14);
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 1.5),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 4,
              height: height,
              decoration: BoxDecoration(
                color: AppColors.white.withValues(alpha: active ? 0.92 : 0.38),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          );
        }),
      ),
    );
  }
}
