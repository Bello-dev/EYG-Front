import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/neo/neo.dart';
import '../../../core/router/app_router.dart';
import 'admin_course_actions.dart';
import 'editors/course_metadata_editor.dart';

class AdminCourseCreateScreen extends ConsumerStatefulWidget {
  const AdminCourseCreateScreen({super.key});

  @override
  ConsumerState<AdminCourseCreateScreen> createState() =>
      _AdminCourseCreateScreenState();
}

class _AdminCourseCreateScreenState
    extends ConsumerState<AdminCourseCreateScreen> {
  bool _isSaving = false;
  final _editorKey = GlobalKey<CourseMetadataEditorState>();

  void _showSnack(String message, Color color) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message), backgroundColor: color));
  }

  @override
  Widget build(BuildContext context) {
    final actions = ref.read(adminCourseActionsProvider);

    return Scaffold(
      backgroundColor: NeoColors.bg,
      appBar: NeoAppBar(
        eyebrow: 'Contenus',
        fallbackRoute: RoutePaths.adminCourses,
        title: Text(tr('admin.courses_create_title')),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: CourseMetadataEditor(key: _editorKey),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _isSaving
                      ? null
                      : () async {
                          final result = _editorKey.currentState?.buildResult();
                          if (result == null) return;
                          final created = await actions.saveCourse(
                            existing: null,
                            result: result,
                            onSavingChanged: (v) =>
                                setState(() => _isSaving = v),
                            showSnack: _showSnack,
                          );
                          if (!context.mounted) return;
                          if (created != null) {
                            context.go(
                              RoutePaths.adminCourseDetailPath(created.id),
                            );
                          }
                        },
                  child: _isSaving
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(tr('admin.courses_create')),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
