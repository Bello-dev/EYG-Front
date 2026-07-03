import 'package:flutter/material.dart';

import 'admin_edit_state.dart';
import 'admin_entity_edit_controls.dart';

/// @deprecated Use [AdminEntityEditControls] embedded on each content block.
@Deprecated('Use AdminEntityEditControls on each entity instead.')
class AdminEditToolbar extends StatelessWidget {
  const AdminEditToolbar({
    super.key,
    required this.entityKey,
    required this.editState,
    required this.isSaving,
    required this.onEdit,
    required this.onFinish,
    required this.onSave,
    required this.onCancel,
  });

  final String entityKey;
  final AdminCourseEditState editState;
  final bool isSaving;
  final VoidCallback onEdit;
  final VoidCallback onFinish;
  final VoidCallback onSave;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) => AdminEntityEditControls(
    entityKey: entityKey,
    editState: editState,
    isSaving: isSaving,
    onEdit: onEdit,
    onFinish: onFinish,
    onSave: onSave,
    onCancel: onCancel,
  );
}
