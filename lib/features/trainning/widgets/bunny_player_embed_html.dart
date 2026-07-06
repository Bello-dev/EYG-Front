/// Shared Bunny Stream embed URL + in-page script helpers for WebView.
class BunnyPlayerEmbedHtml {
  static String ensurePlayerJsUrl(String rawUrl) {
    final uri = Uri.tryParse(rawUrl);
    if (uri == null) return rawUrl;
    final updated = Map<String, String>.from(uri.queryParameters)
      ..['playerjs'] = 'true'
      ..['_mh'] = DateTime.now().millisecondsSinceEpoch.toString();
    return uri.replace(queryParameters: updated).toString();
  }

  /// Injected on the Bunny player page after load (same origin as the embed).
  ///
  /// Hides only the native Bunny fullscreen control (double arrow).
  /// Volume, progress bar, and all other controls are untouched.
  static const String injectScript = r'''
(function() {
  if (window.__mentorherPlayerInjected) return;
  window.__mentorherPlayerInjected = true;

  function hideNativeFullscreenButton() {
    if (!document.getElementById('mentorher-player-styles')) {
      var style = document.createElement('style');
      style.id = 'mentorher-player-styles';
      style.textContent = [
        '[data-plyr="fullscreen"],',
        'media-fullscreen-button,',
        '.plyr__controls button[data-plyr="fullscreen"] {',
        '  display: none !important;',
        '}'
      ].join('\n');
      document.head.appendChild(style);
    }
    document.querySelectorAll(
      '[data-plyr="fullscreen"], media-fullscreen-button'
    ).forEach(function(el) {
      el.style.setProperty('display', 'none', 'important');
    });
  }

  function post(event, data) {
    var payload = JSON.stringify(Object.assign({ event: event }, data || {}));
    if (window.MentorHerPlayer && window.MentorHerPlayer.postMessage) {
      window.MentorHerPlayer.postMessage(payload);
    }
  }

  hideNativeFullscreenButton();

  var lastTime = 0;
  var lastDuration = 0;
  var poller = null;
  var endedPosted = false;
  var hasStartedPlayback = false;

  function isAtStreamEnd(seconds, duration) {
    return duration > 0 && seconds > 0 && seconds + 1.5 >= duration;
  }

  function postEndedFromPlayer(reason) {
    if (endedPosted) return;
    var current = lastTime;
    var total = lastDuration;
    if (!isAtStreamEnd(current, total)) return;
    endedPosted = true;
    post('ended', {
      seconds: Math.max(current, total),
      duration: total,
      reason: reason || 'ended'
    });
  }

  function postProgress() {
    var video = document.querySelector('video');
    if (!video) return;
    lastTime = Number(video.currentTime || lastTime || 0);
    lastDuration = Number(video.duration || lastDuration || 0);
    post('timeupdate', { seconds: lastTime, duration: lastDuration });
    if (hasStartedPlayback && isAtStreamEnd(lastTime, lastDuration)) {
      postEndedFromPlayer('progress_at_end');
    }
  }

  function ensurePolling() {
    if (poller) return;
    poller = setInterval(postProgress, 1000);
  }

  function attachToVideo(video) {
    if (!video || video.__mentorherAttached) return;
    video.__mentorherAttached = true;

    video.addEventListener('loadedmetadata', function() {
      post('ready');
      postProgress();
      ensurePolling();
    });
    video.addEventListener('play', function() {
      hasStartedPlayback = true;
      post('play');
      ensurePolling();
    });
    video.addEventListener('pause', function() {
      post('pause');
      postProgress();
      if (hasStartedPlayback) {
        postEndedFromPlayer('pause_at_end');
      }
    });
    video.addEventListener('timeupdate', function() {
      lastTime = Number(video.currentTime || 0);
      lastDuration = Number(video.duration || lastDuration || 0);
      post('timeupdate', { seconds: lastTime, duration: lastDuration });
      if (hasStartedPlayback && isAtStreamEnd(lastTime, lastDuration)) {
        postEndedFromPlayer('timeupdate_at_end');
      }
    });
    video.addEventListener('ended', function() {
      postEndedFromPlayer('ended');
    });
    video.addEventListener('error', function() {
      post('error', { message: 'video_error' });
    });

    if (video.readyState >= 1) {
      post('ready');
      postProgress();
      ensurePolling();
    }
  }

  function findVideo() {
    return document.querySelector('video');
  }

  attachToVideo(findVideo());
  if (!findVideo() && typeof MutationObserver !== 'undefined') {
    new MutationObserver(function() {
      hideNativeFullscreenButton();
      attachToVideo(findVideo());
    }).observe(document.documentElement, { childList: true, subtree: true });
  }

  setTimeout(function() {
    hideNativeFullscreenButton();
    attachToVideo(findVideo());
    ensurePolling();
    postProgress();
  }, 2500);
})();
''';
}
