import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/features/trainning/ui/final_exam_copy.dart';
import 'package:mentor_her/repositories/training_repository.dart';

import '../responsive_test_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('final exam copy resolves French strings', (tester) async {
    await pumpLocalizedApp(
      tester,
      locale: const Locale('fr'),
      withProviderScope: false,
      home: Builder(
        builder: (context) {
          final hint = finalExamUnlockHint(
            context,
            unlock: const FinalQuizUnlockResult(
              canUnlock: false,
              unlockReason: null,
              globalProgressPercent: 20,
              minRequired: 65,
              allSectionQuizzesPassed: true,
            ),
            courseCompleted: false,
          );
          final badge = finalExamBadgeLabel(
            context,
            courseCompleted: false,
            canUnlock: false,
          );

          return Scaffold(
            body: Column(
              children: [
                Text(badge, key: const Key('badge')),
                Text(hint, key: const Key('hint')),
              ],
            ),
          );
        },
      ),
    );

    expect(find.textContaining('training.final_exam'), findsNothing);
    expect(find.text('Verrouillé'), findsOneWidget);
    expect(find.textContaining('20 % effectués, 65 % requis'), findsOneWidget);
  }, skip: true);
}
