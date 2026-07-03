import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

enum AdminModuleSavePhase {
  savingMetadata,
  uploading,
  finalizing,
  processingVideo,
}

class AdminModuleSaveProgress {
  const AdminModuleSaveProgress({
    required this.phase,
    required this.value,
  });

  final AdminModuleSavePhase phase;
  final double value;

  int get percent => (value.clamp(0.0, 1.0) * 100).round();

  String get label => switch (phase) {
        AdminModuleSavePhase.savingMetadata =>
          tr('admin.courses_save_saving_metadata'),
        AdminModuleSavePhase.uploading => tr('admin.courses_save_uploading'),
        AdminModuleSavePhase.finalizing => tr('admin.courses_save_finalizing'),
        AdminModuleSavePhase.processingVideo =>
          tr('admin.courses_save_processing_video'),
      };

  static AdminModuleSaveProgress metadata([double value = 0.03]) =>
      AdminModuleSaveProgress(
        phase: AdminModuleSavePhase.savingMetadata,
        value: value,
      );

  static AdminModuleSaveProgress upload(double fraction) =>
      AdminModuleSaveProgress(
        phase: AdminModuleSavePhase.uploading,
        value: 0.05 + fraction.clamp(0.0, 1.0) * 0.80,
      );

  static const finalizing = AdminModuleSaveProgress(
    phase: AdminModuleSavePhase.finalizing,
    value: 0.88,
  );

  static AdminModuleSaveProgress processing(double fraction) =>
      AdminModuleSaveProgress(
        phase: AdminModuleSavePhase.processingVideo,
        value: 0.90 + fraction.clamp(0.0, 1.0) * 0.10,
      );
}

class AdminModuleSaveProgressOverlay extends StatelessWidget {
  const AdminModuleSaveProgressOverlay({
    super.key,
    required this.progress,
  });

  final AdminModuleSaveProgress progress;

  @override
  Widget build(BuildContext context) {
    return AbsorbPointer(
      child: ColoredBox(
        color: Colors.black.withValues(alpha: 0.45),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Card(
              margin: const EdgeInsets.symmetric(horizontal: 24),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      progress.label,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 16),
                    LinearProgressIndicator(value: progress.value),
                    const SizedBox(height: 8),
                    Text(
                      '${progress.percent}%',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (progress.phase == AdminModuleSavePhase.processingVideo) ...[
                      const SizedBox(height: 12),
                      Text(
                        tr('admin.courses_save_processing_video_hint'),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
