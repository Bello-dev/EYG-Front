import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../model/admin_models.dart';

class AdminPublishBar extends StatelessWidget {
  const AdminPublishBar({
    super.key,
    required this.course,
    required this.isSaving,
    required this.onValidate,
    required this.onPublish,
    required this.onUnpublish,
  });

  final AdminCourseModel course;
  final bool isSaving;
  final VoidCallback onValidate;
  final VoidCallback onPublish;
  final VoidCallback onUnpublish;

  @override
  Widget build(BuildContext context) {
    final canPublish = course.validation.canPublish;
    return Material(
      elevation: 10,
      color: AppColors.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                canPublish
                    ? tr('admin.courses_validation_ready')
                    : course.validation.issues.firstOrNull?.message ??
                          tr('admin.courses_publish_blocked'),
                style: TextStyle(
                  color: canPublish ? AppColors.success : AppColors.warning,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: isSaving ? null : onValidate,
                    icon: const Icon(Icons.fact_check_outlined, size: 18),
                    label: Text(tr('admin.courses_validate')),
                  ),
                  FilledButton.icon(
                    onPressed: isSaving || !canPublish ? null : onPublish,
                    icon: const Icon(Icons.publish_outlined, size: 18),
                    label: Text(tr('admin.courses_publish')),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.success,
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: isSaving || !course.isPublished
                        ? null
                        : onUnpublish,
                    icon: const Icon(Icons.visibility_off_outlined, size: 18),
                    label: Text(tr('admin.courses_unpublish')),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
