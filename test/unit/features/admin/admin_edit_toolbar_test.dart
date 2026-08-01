import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/features/admin/course_authoring/admin_edit_state.dart';
import 'package:mentor_her/features/admin/course_authoring/admin_entity_edit_controls.dart';

void main() {
  testWidgets('AdminEntityEditControls shows cancel and save when dirty', (
    tester,
  ) async {
    const entityKey = 'module:1';
    const state = AdminCourseEditState(
      entities: {
        entityKey: const AdminEditEntityState(phase: AdminEditPhase.dirty),
      },
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AdminEntityEditControls(
            entityKey: entityKey,
            editState: state,
            isSaving: false,
            onEdit: () {},
            onFinish: () {},
            onSave: () {},
            onCancel: () {},
          ),
        ),
      ),
    );

    expect(find.byType(TextButton), findsOneWidget);
    expect(find.byType(FilledButton), findsOneWidget);
  });

  testWidgets(
    'AdminEntityEditControls stacks save and cancel on narrow screens',
    (tester) async {
      const entityKey = 'module:1';
      const state = AdminCourseEditState(
        entities: {
          entityKey: const AdminEditEntityState(phase: AdminEditPhase.dirty),
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 320,
              child: AdminEntityEditControls(
                entityKey: entityKey,
                editState: state,
                isSaving: false,
                onEdit: () {},
                onFinish: () {},
                onSave: () {},
                onCancel: () {},
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.byType(FilledButton), findsOneWidget);
      expect(find.byType(TextButton), findsOneWidget);
    },
  );
}
