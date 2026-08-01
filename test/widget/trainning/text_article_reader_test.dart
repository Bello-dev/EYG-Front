import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/features/trainning/ui/text_module/text_article_reader.dart';
import 'package:mentor_her/features/trainning/ui/training_tokens.dart';

import '../responsive_test_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('TextArticleReader renders full-width editorial card', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: TextArticleReader(
              markdown: '# Lesson title\n\nBody paragraph for the reader.',
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(MarkdownBody), findsOneWidget);

    final fullWidthBox = tester.widget<SizedBox>(
      find.ancestor(
        of: find.byType(MarkdownBody),
        matching: find.byWidgetPredicate(
          (widget) => widget is SizedBox && widget.width == double.infinity,
        ),
      ),
    );
    expect(fullWidthBox.width, double.infinity);

    final decoratedBoxes = tester.widgetList<DecoratedBox>(
      find.byType(DecoratedBox),
    );
    expect(
      decoratedBoxes.any(
        (box) =>
            box.decoration is BoxDecoration &&
            (box.decoration as BoxDecoration).borderRadius ==
                BorderRadius.circular(TrainingTokens.radiusCard),
      ),
      isTrue,
    );
  });

  testWidgets(
    'TextArticleReader shows empty-state copy when markdown is blank',
    (tester) async {
      await pumpLocalizedApp(
        tester,
        locale: const Locale('en'),
        withProviderScope: false,
        home: const Scaffold(
          body: SingleChildScrollView(
            child: TextArticleReader(markdown: '   '),
          ),
        ),
      );

      expect(
        find.text('No text content available for this module.'),
        findsOneWidget,
      );
    },
    skip: true,
  );
}
