import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../core/layout/responsive.dart';
import '../../../../core/theme/app_colors.dart';
import '../../model/admin_models.dart';
import '../../../trainning/ui/progress_pill.dart';
import '../models/admin_form_results.dart';

/// Preview card for a module draft (new module or pending asset on save).
class AdminModuleDraftPreview extends StatelessWidget {
  const AdminModuleDraftPreview({
    super.key,
    required this.draft,
    required this.sectionTitle,
    this.pendingAssetFilename,
    this.existingModule,
  });

  final ModuleFormResult draft;
  final String sectionTitle;
  final String? pendingAssetFilename;
  final AdminModuleModel? existingModule;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 380;
    final needsAsset = draft.type != 'TEXT_ARTICLE';
    final hasPending =
        pendingAssetFilename != null && pendingAssetFilename!.trim().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(
            horizontal: context.pageHorizontalPadding,
            vertical: compact ? 16 : 22,
          ),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.primaryDeep, AppColors.primary],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ProgressPill(label: draft.type, icon: Icons.layers_rounded),
                  ProgressPill(
                    label: sectionTitle,
                    icon: Icons.auto_stories_rounded,
                  ),
                  if (draft.durationMinutes != null &&
                      draft.durationMinutes! > 0)
                    ProgressPill(
                      label: '${draft.durationMinutes} min',
                      icon: Icons.timelapse_rounded,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                draft.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            context.pageHorizontalPadding,
            16,
            context.pageHorizontalPadding,
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (draft.type == 'TEXT_ARTICLE' &&
                  draft.textContent.trim().isNotEmpty) ...[
                Text(
                  draft.textContent.trim(),
                  maxLines: 8,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (needsAsset) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.12),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        hasPending
                            ? Icons.upload_file_rounded
                            : Icons.info_outline_rounded,
                        color: hasPending
                            ? AppColors.primary
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          hasPending
                              ? tr(
                                  'admin.courses_new_module_preview_pending',
                                  namedArgs: {
                                    'filename': pendingAssetFilename!,
                                  },
                                )
                              : existingModule != null &&
                                    _hasAsset(existingModule!)
                              ? tr('admin.courses_replace_asset')
                              : tr('admin.courses_new_module_preview_no_asset'),
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: hasPending
                                ? AppColors.textPrimary
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  bool _hasAsset(AdminModuleModel module) {
    return module.assetStatus == 'READY' ||
        module.originalFilename.isNotEmpty ||
        (module.accessUrl?.isNotEmpty ?? false);
  }
}
