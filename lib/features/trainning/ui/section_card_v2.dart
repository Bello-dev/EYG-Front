import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../core/neo/neo_shapes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../model/training_models.dart';
import 'locked_overlay.dart';
import 'module_row_v2.dart';
import 'training_tokens.dart';

class SectionCardV2 extends StatefulWidget {
  const SectionCardV2({
    super.key,
    required this.section,
    required this.progressPercent,
    required this.completed,
    required this.sectionLocked,
    required this.quizUnlocked,
    required this.requiredCompleted,
    required this.completedModuleIds,
    required this.inProgressModuleIds,
    required this.moduleTypeLabel,
    required this.onModuleTap,
    required this.onQuizTap,
    required this.quizPassed,
    this.onAddModuleTap,
    this.adminMode = false,
    this.forceExpanded = false,
    this.onHeaderTap,
    this.bodyEditor,
    this.headerTrailing,
  });

  final SectionModel section;
  final int progressPercent;
  final bool completed;
  final bool sectionLocked;
  final bool quizUnlocked;
  final bool requiredCompleted;
  final Set<String> completedModuleIds;
  final Set<String> inProgressModuleIds;
  final String Function(String type) moduleTypeLabel;
  final ValueChanged<ModuleModel> onModuleTap;
  final VoidCallback onQuizTap;
  final VoidCallback? onAddModuleTap;
  final bool quizPassed;
  final bool adminMode;
  final bool forceExpanded;
  final VoidCallback? onHeaderTap;
  final Widget? bodyEditor;
  final Widget? headerTrailing;

  @override
  State<SectionCardV2> createState() => _SectionCardV2State();
}

class _SectionCardV2State extends State<SectionCardV2> {
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _expanded = widget.forceExpanded;
  }

  @override
  void didUpdateWidget(covariant SectionCardV2 oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.forceExpanded && !_expanded) {
      _expanded = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final section = widget.section;
    final compact = MediaQuery.sizeOf(context).width < 380;

    final isLocked = widget.adminMode ? false : widget.sectionLocked;
    final showQuizCTA = widget.adminMode || section.quiz != null;

    final headerTone = widget.completed
        ? AppColors.impact
        : widget.requiredCompleted
        ? AppColors.equality
        : AppColors.primary;

    final meta = <Widget>[
      _MetaChip(
        icon: Icons.layers_rounded,
        label: tr(
          'training.section_modules_count',
          namedArgs: {'count': '${section.modules.length}'},
        ),
        tone: AppColors.primary,
        compact: compact,
      ),
      if (showQuizCTA)
        _MetaChip(
          icon: Icons.quiz_rounded,
          label: widget.adminMode
              ? tr('admin.courses_section_quiz')
              : widget.quizPassed
              ? tr('training.section_quiz_passed_label')
              : tr('training.section_quiz_label'),
          tone: widget.quizPassed && !widget.adminMode
              ? AppColors.impact
              : AppColors.equality,
          compact: compact,
        ),
      if (!widget.adminMode)
        _MetaChip(
          icon: widget.completed
              ? Icons.verified_rounded
              : Icons.timelapse_rounded,
          label: widget.completed
              ? tr('training.section_complete_label')
              : '${widget.progressPercent}%',
          tone: widget.completed ? AppColors.impact : AppColors.primary,
          compact: compact,
        ),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Stack(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            decoration: TrainingTokens.editorialCardDecoration(
              backgroundColor: AppColors.surface,
            ),
            child: Column(
              children: [
                InkWell(
                  onTap: () {
                    if (widget.onHeaderTap != null) {
                      widget.onHeaderTap!();
                      return;
                    }
                    setState(() => _expanded = !_expanded);
                  },
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: headerTone.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: headerTone.withValues(alpha: 0.22),
                                ),
                              ),
                              child: Icon(
                                widget.completed
                                    ? Icons.verified_rounded
                                    : Icons.auto_stories_rounded,
                                color: headerTone,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    section.title,
                                    style: AppTextStyles.headlineSmall.copyWith(
                                      color: AppColors.textPrimary,
                                      height: 1.05,
                                    ),
                                  ),
                                  if ((section.description ?? '')
                                      .trim()
                                      .isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      section.description!,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.bodySmall.copyWith(
                                        color: AppColors.textSecondary,
                                        fontWeight: FontWeight.w500,
                                        height: 1.25,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            Icon(
                              _expanded
                                  ? Icons.expand_less_rounded
                                  : Icons.expand_more_rounded,
                              color: AppColors.textSecondary,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (compact)
                          Row(
                            children: [
                              for (var i = 0; i < meta.length; i++) ...[
                                Expanded(child: meta[i]),
                                if (i != meta.length - 1)
                                  const SizedBox(width: 8),
                              ],
                            ],
                          )
                        else
                          Wrap(spacing: 8, runSpacing: 8, children: meta),
                        if (!widget.adminMode) ...[
                          const SizedBox(height: 12),
                          _SectionProgressBar(
                            progress: widget.progressPercent / 100,
                            tone: headerTone,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                if (widget.adminMode && widget.headerTrailing != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 0),
                    child: Center(child: widget.headerTrailing),
                  ),
                if (widget.bodyEditor != null) ...[
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                    child: widget.bodyEditor,
                  ),
                  const Divider(height: 1),
                ],
                AnimatedCrossFade(
                  duration: const Duration(milliseconds: 240),
                  crossFadeState: _expanded
                      ? CrossFadeState.showSecond
                      : CrossFadeState.showFirst,
                  firstChild: const SizedBox(height: 0),
                  secondChild: Column(
                    children: [
                      const Divider(height: 1),
                      for (final module in section.modules) ...[
                        ModuleRowV2(
                          module: module,
                          moduleTypeLabel: widget.moduleTypeLabel,
                          isCompleted: widget.completedModuleIds.contains(
                            module.id,
                          ),
                          isInProgress: widget.inProgressModuleIds.contains(
                            module.id,
                          ),
                          onTap: () => widget.onModuleTap(module),
                        ),
                        if (module.id != section.modules.last.id)
                          Divider(
                            height: 1,
                            color: AppColors.primary.withValues(alpha: 0.08),
                          ),
                      ],
                      if (widget.adminMode &&
                          widget.onAddModuleTap != null) ...[
                        const Divider(height: 1),
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            14,
                            12,
                            14,
                            showQuizCTA ? 0 : 14,
                          ),
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: OutlinedButton.icon(
                              onPressed: widget.onAddModuleTap,
                              icon: Icon(
                                Icons.add_rounded,
                                size: compact ? 18 : 20,
                              ),
                              label: Text(
                                tr('admin.courses_add_module'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.primary,
                                padding: EdgeInsets.symmetric(
                                  horizontal: compact ? 10 : 14,
                                ),
                                minimumSize: Size(0, compact ? 40 : 44),
                                shape: const NeoLedgeBorder(
                                  side: BorderSide(
                                    color: Color(0xFFE5EAF2),
                                    width: 2,
                                  ),
                                  depth: 3,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                      if (showQuizCTA) ...[
                        const Divider(height: 1),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                          child: SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: widget.quizUnlocked
                                  ? widget.onQuizTap
                                  : null,
                              icon: const Icon(Icons.quiz_rounded, size: 20),
                              label: Text(
                                widget.adminMode
                                    ? tr('admin.courses_view_section_quiz')
                                    : widget.quizPassed
                                    ? tr('training.retake_quiz')
                                    : tr('training.take_section_quiz'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: AppColors.white,
                                padding: EdgeInsets.symmetric(
                                  horizontal: compact ? 12 : 16,
                                  vertical: compact ? 12 : 14,
                                ),
                                visualDensity: compact
                                    ? VisualDensity.compact
                                    : VisualDensity.standard,
                                shape: const NeoLedgeBorder(
                                  ledgeColor: Color(0xFF0A3A6E),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (isLocked)
            LockedOverlay(
              reason: context.tr('training.status_locked'),
              compact: true,
            ),
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({
    required this.icon,
    required this.label,
    required this.tone,
    this.compact = false,
  });

  final IconData icon;
  final String label;
  final Color tone;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.sizeOf(context).width;
    final textMaxW = screenW < 380 ? 110.0 : 220.0;
    final padding = compact
        ? const EdgeInsets.symmetric(horizontal: 8, vertical: 6)
        : null;
    final iconSize = compact ? 13.0 : 14.0;
    final font = (compact ? AppTextStyles.labelSmall : AppTextStyles.labelSmall)
        .copyWith(
          color: tone,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.2,
          fontSize: compact ? 11 : null,
        );

    return Container(
      padding:
          padding ?? const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(TrainingTokens.radiusPill),
        border: Border.all(color: tone.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: compact ? MainAxisSize.max : MainAxisSize.min,
        children: [
          if (!compact) ...[
            Icon(icon, size: iconSize, color: tone),
            const SizedBox(width: 6),
          ],
          if (compact) ...[
            Icon(icon, size: iconSize, color: tone),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                softWrap: false,
                style: font,
              ),
            ),
          ] else
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: textMaxW),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                softWrap: false,
                style: font,
              ),
            ),
        ],
      ),
    );
  }
}

class _SectionProgressBar extends StatelessWidget {
  const _SectionProgressBar({required this.progress, required this.tone});

  final double progress;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    final p = TrainingTokens.clamp01(progress);
    return Container(
      height: 10,
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.10)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) => Align(
          alignment: Alignment.centerLeft,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOutCubic,
            width: constraints.maxWidth * p,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              gradient: LinearGradient(
                colors: [
                  tone.withValues(alpha: 0.92),
                  Color.lerp(
                    tone,
                    AppColors.integrity,
                    0.35,
                  )!.withValues(alpha: 0.92),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
