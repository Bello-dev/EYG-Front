import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/features/trainning/widgets/secure_video_player.dart';

void main() {
  group('isAllowedEmbedNavigation', () {
    const embedUrl = 'https://iframe.mediadelivery.net/embed/123/video';

    test('blocks javascript, data, and file schemes', () {
      expect(
        isAllowedEmbedNavigation(
          embedUrl: embedUrl,
          requestUrl: 'javascript:alert(1)',
        ),
        isFalse,
      );
      expect(
        isAllowedEmbedNavigation(
          embedUrl: embedUrl,
          requestUrl: 'data:text/html,<script>alert(1)</script>',
        ),
        isFalse,
      );
      expect(
        isAllowedEmbedNavigation(
          embedUrl: embedUrl,
          requestUrl: 'file:///etc/passwd',
        ),
        isFalse,
      );
    });

    test('allows Bunny CDN hosts', () {
      expect(
        isAllowedEmbedNavigation(embedUrl: embedUrl, requestUrl: embedUrl),
        isTrue,
      );
      expect(
        isAllowedEmbedNavigation(
          embedUrl: embedUrl,
          requestUrl: 'https://vz-abc.b-cdn.net/video.mp4',
        ),
        isTrue,
      );
    });

    test('blocks unrelated external hosts', () {
      expect(
        isAllowedEmbedNavigation(
          embedUrl: embedUrl,
          requestUrl: 'https://evil.example/phish',
        ),
        isFalse,
      );
    });
  });
}
