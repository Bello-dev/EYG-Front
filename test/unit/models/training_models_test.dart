import 'package:flutter_test/flutter_test.dart';
import 'package:omundu/features/trainning/model/training_models.dart';

void main() {
  group('ModuleModel.fromJson', () {
    test('preserves the mobile offline media source', () {
      final module = ModuleModel.fromJson({
        'id': 'video-1',
        'title': 'Introduction',
        'type': 'VIDEO_MP4',
        'access_type': 'signed_embed',
        'access_url': 'https://iframe.example/embed/video-1',
        'offline_access_type': 'mp4_fallback',
        'offline_access_url': 'https://cdn.example/video-1/play_720p.mp4',
        'offline_resolution': '720p',
      });

      expect(module.usesSignedEmbed, isTrue);
      expect(module.offlineAccessType, 'mp4_fallback');
      expect(
        module.offlineResourceUrl,
        'https://cdn.example/video-1/play_720p.mp4',
      );
      expect(module.offlineResolution, '720p');

      final roundTrip = ModuleModel.fromJson(module.toJson());
      expect(roundTrip.offlineResourceUrl, module.offlineResourceUrl);
      expect(roundTrip.offlineAccessType, module.offlineAccessType);
    });

    test('normalizes an empty offline URL to null', () {
      final module = ModuleModel.fromJson({
        'id': 'audio-1',
        'title': 'Audio',
        'type': 'AUDIO_MP3',
        'offline_access_url': '  ',
      });

      expect(module.offlineResourceUrl, isNull);
    });
  });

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
