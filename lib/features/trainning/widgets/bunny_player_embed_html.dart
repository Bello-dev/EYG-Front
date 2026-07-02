/// Shared Bunny Stream embed HTML + URL helpers for WebView and Flutter Web.
class BunnyPlayerEmbedHtml {
  static String ensurePlayerJsUrl(String rawUrl) {
    final uri = Uri.tryParse(rawUrl);
    if (uri == null) return rawUrl;
    final updated = Map<String, String>.from(uri.queryParameters)
      ..['playerjs'] = 'true'
      ..['_mh'] = DateTime.now().millisecondsSinceEpoch.toString();
    return uri.replace(queryParameters: updated).toString();
  }

  static String build(String rawUrl) {
    final source = const HtmlEscape().convert(ensurePlayerJsUrl(rawUrl));
    return '''
<!doctype html>
<html>
  <head>
    <meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no">
    <style>
      html, body { margin: 0; padding: 0; width: 100%; height: 100%; background: #050505; overflow: hidden; }
      iframe { border: 0; width: 100%; height: 100%; display: block; background: #050505; }
    </style>
    <script src="https://assets.mediadelivery.net/playerjs/playerjs-latest.min.js"></script>
  </head>
  <body>
    <iframe id="mentorher-player" src="$source" allow="autoplay; fullscreen; picture-in-picture" allowfullscreen></iframe>
    <script>
      const iframe = document.getElementById('mentorher-player');
      let player = null;
      let lastTime = 0;
      let lastDuration = 0;
      let poller = null;

      function post(event, data) {
        const payload = JSON.stringify(Object.assign({event: event}, data || {}));
        if (window.MentorHerPlayer && window.MentorHerPlayer.postMessage) {
          window.MentorHerPlayer.postMessage(payload);
        }
      }

      function postProgress() {
        try {
          player.getCurrentTime(function(seconds) {
            lastTime = Number(seconds || lastTime || 0);
            player.getDuration(function(duration) {
              lastDuration = Number(duration || lastDuration || 0);
              post('timeupdate', {seconds: lastTime, duration: lastDuration});
            });
          });
        } catch (error) {
          post('error', {message: String(error || '')});
        }
      }

      function ensurePolling() {
        if (poller) return;
        poller = setInterval(postProgress, 2000);
      }

      player = new playerjs.Player(iframe);
      player.on('ready', function() {
        post('ready');
        postProgress();
        ensurePolling();
      });
      player.on('play', function() { post('play'); ensurePolling(); });
      player.on('pause', function() { post('pause'); postProgress(); });
      player.on('timeupdate', function(data) {
        lastTime = data && data.seconds ? data.seconds : 0;
        lastDuration = data && data.duration ? data.duration : lastDuration;
        post('timeupdate', {seconds: lastTime, duration: lastDuration});
      });
      player.on('ended', function() { postProgress(); post('ended'); });
      player.on('error', function(error) { post('error', {message: String(error || '')}); });
    </script>
  </body>
</html>
''';
  }
}

/// Minimal escape helper without importing flutter foundation.
class HtmlEscape {
  const HtmlEscape();

  String convert(String text) => text
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&#39;');
}
