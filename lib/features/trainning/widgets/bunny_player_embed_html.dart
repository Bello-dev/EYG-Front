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
      let endedPosted = false;
      let hasStartedPlayback = false;

      function post(event, data) {
        const payload = JSON.stringify(Object.assign({event: event}, data || {}));
        if (window.MentorHerPlayer && window.MentorHerPlayer.postMessage) {
          window.MentorHerPlayer.postMessage(payload);
        }
      }

      function readTimeupdateData(data) {
        if (typeof data === 'number') {
          lastTime = Number(data || 0);
          return;
        }
        if (!data || typeof data !== 'object') {
          return;
        }
        const seconds = data.seconds ?? data.currentTime ?? data.time;
        const duration = data.duration ?? data.totalTime;
        if (seconds != null) {
          lastTime = Number(seconds || 0);
        }
        if (duration != null && Number(duration) > 0) {
          lastDuration = Number(duration);
        }
      }

      function isAtStreamEnd(seconds, duration) {
        return duration > 0 && seconds > 0 && seconds + 1.5 >= duration;
      }

      function postEndedFromPlayer(reason) {
        if (endedPosted || !player) return;
        try {
          player.getCurrentTime(function(seconds) {
            const current = Number(seconds || lastTime || 0);
            player.getDuration(function(duration) {
              const total = Number(duration || lastDuration || 0);
              if (current > 0) lastTime = current;
              if (total > 0) lastDuration = total;
              if (!isAtStreamEnd(lastTime, lastDuration)) return;
              endedPosted = true;
              const endPosition = Math.max(lastTime, lastDuration);
              post('ended', {
                seconds: endPosition,
                duration: lastDuration,
                reason: reason || 'ended',
              });
            });
          });
        } catch (error) {
          post('error', {message: String(error || '')});
        }
      }

      function postProgress() {
        try {
          player.getCurrentTime(function(seconds) {
            lastTime = Number(seconds || lastTime || 0);
            player.getDuration(function(duration) {
              lastDuration = Number(duration || lastDuration || 0);
              post('timeupdate', {seconds: lastTime, duration: lastDuration});
              if (hasStartedPlayback && isAtStreamEnd(lastTime, lastDuration)) {
                postEndedFromPlayer('progress_at_end');
              }
            });
          });
        } catch (error) {
          post('error', {message: String(error || '')});
        }
      }

      function ensurePolling() {
        if (poller) return;
        poller = setInterval(postProgress, 1000);
      }

      player = new playerjs.Player(iframe);
      player.on('ready', function() {
        post('ready');
        postProgress();
        ensurePolling();
      });
      player.on('play', function() {
        hasStartedPlayback = true;
        post('play');
        ensurePolling();
      });
      player.on('pause', function() {
        post('pause');
        postProgress();
        if (hasStartedPlayback) {
          postEndedFromPlayer('pause_at_end');
        }
      });
      player.on('timeupdate', function(data) {
        readTimeupdateData(data);
        post('timeupdate', {seconds: lastTime, duration: lastDuration});
        if (hasStartedPlayback && isAtStreamEnd(lastTime, lastDuration)) {
          postEndedFromPlayer('timeupdate_at_end');
        }
      });
      player.on('ended', function() {
        postEndedFromPlayer('ended');
      });
      player.on('error', function(error) {
        post('error', {message: String(error || '')});
      });

      setTimeout(function() {
        ensurePolling();
        postProgress();
      }, 2500);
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
