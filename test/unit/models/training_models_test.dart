import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/features/trainning/model/training_models.dart';

void main() {
  group('SectionModel.fromJson', () {
    test('ignores empty quiz object returned when section has no quiz', () {
      final section = SectionModel.fromJson({
        'id': 'section-1',
        'title': 'Introduction',
        'quiz': <String, dynamic>{},
      });

      expect(section.quiz, isNull);
    });

    test('parses quiz when id is present', () {
      final section = SectionModel.fromJson({
        'id': 'section-1',
        'title': 'Foundations',
        'quiz': {
          'id': 'quiz-1',
          'quiz_type': 'SECTION',
          'quiz_type_display': 'Section quiz',
        },
      });

      expect(section.quiz, isNotNull);
      expect(section.quiz!.id, 'quiz-1');
    });
  });
}
