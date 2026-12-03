import 'package:flutter_test/flutter_test.dart';
import 'package:omundu/features/trainning/widgets/bunny_player_embed_html.dart';
import 'package:omundu/features/trainning/widgets/secure_video_player.dart';

void main() {
  group('BunnyPlayerEmbedHtml', () {
    test('ensurePlayerJsUrl adds playerjs, playsinline and cache buster', () {
      final url = BunnyPlayerEmbedHtml.ensurePlayerJsUrl(
        'https://iframe.mediadelivery.net/embed/123/video',
      );

      expect(url, contains('playerjs=true'));
      expect(url, contains('playsinline=true'));
      expect(url, contains('_om='));
    });

    test('playerJsCommand asks the iframe to emit timeupdate', () {
      final command = BunnyPlayerEmbedHtml.playerJsCommand(
        method: 'addEventListener',
        value: 'timeupdate',
      );
      expect(command, contains('"context":"player.js"'));
      expect(command, contains('"method":"addEventListener"'));
      expect(command, contains('"value":"timeupdate"'));
    });

    test('inline playback preserves the Bunny signature and expiration', () {
      final url = Uri.parse(
        BunnyPlayerEmbedHtml.ensurePlayerJsUrl(
          'https://iframe.mediadelivery.net/embed/123/video'
          '?token=signature%2Bvalue&expires=1234567890',
        ),
      );

      expect(url.path, '/embed/123/video');
      expect(url.queryParameters, containsPair('token', 'signature+value'));
      expect(url.queryParameters, containsPair('expires', '1234567890'));
      expect(url.queryParameters, containsPair('playsinline', 'true'));
    });

    test('injectScript hides native fullscreen only and bridges events', () {
      const script = BunnyPlayerEmbedHtml.injectScript;

      expect(script, contains('display: none'));
      expect(script, contains('[data-plyr="fullscreen"]'));
      expect(script, contains('media-fullscreen-button'));
      expect(script, isNot(contains('media-volume-range')));
      expect(script, isNot(contains('plyr__volume')));
      expect(script, contains("post('ended'"));
      expect(script, contains('isAtStreamEnd'));
      expect(script, contains('if (video.error)'));
    });
  });

  group('normalizeBunnyPlayerPayload', () {
    test('reads seconds nested under player.js value', () {
      final payload = normalizeBunnyPlayerPayload({
        'context': 'player.js',
        'event': 'timeupdate',
        'value': {'seconds': 12.4, 'duration': 180.2},
      });

      expect(payload?['event'], 'timeupdate');
      expect(payload?['seconds'], 12);
      expect(payload?['duration'], 180);
    });

    test('treats getCurrentTime numbers as progress', () {
      final payload = normalizeBunnyPlayerPayload(
        '{"context":"player.js","event":"getCurrentTime","value":44.2}',
      );

      expect(payload?['event'], 'timeupdate');
      expect(payload?['seconds'], 44);
    });

    test('treats getDuration as a duration event', () {
      final payload = normalizeBunnyPlayerPayload({
        'event': 'getDuration',
        'value': 90,
      });

      expect(payload?['event'], 'duration');
      expect(payload?['duration'], 90);
    });

    test('ignores messages without an event', () {
      expect(normalizeBunnyPlayerPayload({'seconds': 3}), isNull);
      expect(normalizeBunnyPlayerPayload('not-json'), isNull);
    });
  });

  group('shouldCompleteEmbedVideo', () {
    test('returns true when the player reports the end', () {
      expect(
        shouldCompleteEmbedVideo(event: 'ended', seconds: 120, duration: 180),
        isTrue,
      );
      expect(shouldCompleteEmbedVideo(event: 'ended', duration: 90), isTrue);
      expect(shouldCompleteEmbedVideo(event: 'ended', seconds: 60), isTrue);
    });

    test('uses only near-end progress events as an ended fallback', () {
      expect(
        shouldCompleteEmbedVideo(
          event: 'timeupdate',
          seconds: 160,
          duration: 180,
        ),
        isFalse,
      );
      expect(
        shouldCompleteEmbedVideo(
          event: 'timeupdate',
          seconds: 177,
          duration: 180,
        ),
        isTrue,
      );
      expect(
        shouldCompleteEmbedVideo(event: 'play', seconds: 10, duration: 180),
        isFalse,
      );
      expect(shouldCompleteEmbedVideo(event: 'ended'), isFalse);
    });
  });

  group('isIosWebKitUserAgent', () {
    test('treats iPhone Chrome as WebKit', () {
      expect(
        isIosWebKitUserAgent(
          'Mozilla/5.0 (iPhone; CPU iPhone OS 18_5 like Mac OS X) '
          'AppleWebKit/605.1.15 (KHTML, like Gecko) CriOS/150.0.0.0 '
          'Mobile/15E148 Safari/604.1',
        ),
        isTrue,
      );
    });

    test('leaves Android Chrome on the normal web player', () {
      expect(
        isIosWebKitUserAgent(
          'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 '
          '(KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
        ),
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
