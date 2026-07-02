import 'package:flutter_test/flutter_test.dart';
import 'package:mentor_her/features/trainning/widgets/bunny_player_embed_html.dart';
import 'package:mentor_her/features/trainning/widgets/secure_video_player.dart';

void main() {
  group('BunnyPlayerEmbedHtml', () {
    test('posts ended only after player-reported end position', () {
      final html = BunnyPlayerEmbedHtml.build(
        'https://iframe.mediadelivery.net/embed/123/video',
      );

      expect(html.contains('postEndedFromPlayer'), isTrue);
      expect(html.contains("post('ended', {"), isTrue);
      expect(html.contains('isAtStreamEnd'), isTrue);
      expect(html.contains('playerjs=true'), isTrue);
    });
  });

  group('shouldCompleteEmbedVideo', () {
    test('returns true only for ended with progress', () {
      expect(
        shouldCompleteEmbedVideo(event: 'ended', seconds: 120, duration: 180),
        isTrue,
      );
      expect(
        shouldCompleteEmbedVideo(event: 'ended', seconds: 0, duration: 90),
        isTrue,
      );
      expect(
        shouldCompleteEmbedVideo(event: 'ended', seconds: 60, duration: 0),
        isTrue,
      );
    });

    test('rejects non-ended events and empty progress', () {
      expect(
        shouldCompleteEmbedVideo(event: 'timeupdate', seconds: 179, duration: 180),
        isFalse,
      );
      expect(
        shouldCompleteEmbedVideo(event: 'play', seconds: 10, duration: 180),
        isFalse,
      );
      expect(
        shouldCompleteEmbedVideo(event: 'ended', seconds: 0, duration: 0),
        isFalse,
      );
    });
  });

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
