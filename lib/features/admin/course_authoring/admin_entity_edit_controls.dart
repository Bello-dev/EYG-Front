import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import 'admin_edit_state.dart';

/// Compact per-entity edit controls (WordPress-style Modifier / Terminer).
class AdminEntityEditControls extends StatelessWidget {
  const AdminEntityEditControls({
    super.key,
    required this.entityKey,
    required this.editState,
    required this.isSaving,
    required this.onEdit,
    required this.onFinish,
    required this.onSave,
    required this.onCancel,
    this.compact = false,
  });

  final String entityKey;
  final AdminCourseEditState editState;
  final bool isSaving;
  final VoidCallback onEdit;
  final VoidCallback onFinish;
  final VoidCallback onSave;
  final VoidCallback onCancel;
  final bool compact;

  static const _narrowBreakpoint = 380.0;

  @override
  Widget build(BuildContext context) {
    final phase = editState.phaseFor(entityKey);

    return switch (phase) {
      AdminEditPhase.preview => _actionButton(
        context,
        onPressed: isSaving ? null : onEdit,
        icon: Icons.edit_outlined,
        label: tr('admin.edit'),
        foregroundColor: AppColors.primary,
      ),
      AdminEditPhase.editing => _actionButton(
        context,
        onPressed: isSaving ? null : onFinish,
        icon: Icons.check_rounded,
        label: tr('admin.finish'),
        foregroundColor: AppColors.success,
      ),
      AdminEditPhase.dirty => _dirtyActions(context),
    };
  }

  Widget _actionButton(
    BuildContext context, {
    required VoidCallback? onPressed,
    required IconData icon,
    required String label,
    required Color foregroundColor,
  }) {
    return TextButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: compact ? 16 : 18),
      label: Text(label),
      style: TextButton.styleFrom(
        foregroundColor: foregroundColor,
        padding: compact
            ? const EdgeInsets.symmetric(horizontal: 8, vertical: 4)
            : null,
        visualDensity: compact ? VisualDensity.compact : null,
      ),
    );
  }

  Widget _dirtyActions(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < _narrowBreakpoint;

    final cancelButton = TextButton(
      onPressed: isSaving ? null : onCancel,
      style: TextButton.styleFrom(
        foregroundColor: AppColors.textSecondary,
        padding: compact
            ? const EdgeInsets.symmetric(horizontal: 8, vertical: 4)
            : null,
        visualDensity: compact ? VisualDensity.compact : null,
      ),
      child: Text(tr('admin.cancel')),
    );

    final saveButton = FilledButton(
      onPressed: isSaving ? null : onSave,
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        padding: compact
            ? const EdgeInsets.symmetric(horizontal: 12, vertical: 8)
            : const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        visualDensity: compact ? VisualDensity.compact : null,
      ),
      child: isSaving
          ? const SizedBox.square(
              dimension: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.white,
              ),
            )
          : Text(tr('admin.save')),
    );

    if (narrow) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          saveButton,
          const SizedBox(height: 4),
          cancelButton,
        ],
      );
    }

    return Wrap(
      alignment: WrapAlignment.end,
      spacing: 8,
      runSpacing: 4,
      children: [cancelButton, saveButton],
    );
  }
}
