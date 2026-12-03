import 'dart:convert';

/// Shared Bunny Stream embed URL + in-page script helpers for WebView.
class BunnyPlayerEmbedHtml {
  static const playerJsEvents = <String>[
    'ready',
    'play',
    'pause',
    'timeupdate',
    'ended',
  ];

  static String ensurePlayerJsUrl(String rawUrl) {
    final uri = Uri.tryParse(rawUrl);
    if (uri == null) return rawUrl;
    final updated = Map<String, String>.from(uri.queryParameters)
      ..['playerjs'] = 'true'
      // iOS WebKit will not play inline without this, including Chrome.
      ..['playsinline'] = 'true'
      ..['_om'] = DateTime.now().millisecondsSinceEpoch.toString();
    return uri.replace(queryParameters: updated).toString();
  }

  /// player.js command posted into the Bunny iframe.
  static String playerJsCommand({required String method, String? value}) {
    final payload = <String, Object?>{
      'context': 'player.js',
      'version': '0.0.11',
      'method': method,
    };
    if (value != null) payload['value'] = value;
    return jsonEncode(payload);
  }

  /// Injected on the Bunny player page after load (same origin as the embed).
  ///
  /// Hides only the native Bunny fullscreen control (double arrow).
  /// Volume, progress bar, and all other controls are untouched.
  static const String injectScript = r'''
(function() {
  if (window.__omunduPlayerInjected) return;
  window.__omunduPlayerInjected = true;

  function hideNativeFullscreenButton() {
    if (!document.getElementById('omundu-player-styles')) {
      var style = document.createElement('style');
      style.id = 'omundu-player-styles';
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
    if (window.OmunduPlayer && window.OmunduPlayer.postMessage) {
      window.OmunduPlayer.postMessage(payload);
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
    if (!video || video.__omunduAttached) return;
    video.__omunduAttached = true;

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

    if (video.error) {
      post('error', { message: 'video_error' });
    } else if (video.readyState >= 1) {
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

/// Turns Bunny / player.js postMessage payloads into seconds + duration.
///
/// The iframe is cross-origin on web, so this is the only progress signal.
Map<String, dynamic>? normalizeBunnyPlayerPayload(Object? raw) {
  final decoded = _decodePlayerRaw(raw);
  if (decoded is! Map) return null;

  final payload = Map<String, dynamic>.from(decoded);
  final originalEvent = payload['event']?.toString().trim().toLowerCase() ?? '';
  _mergePlayerValue(payload, payload['data'], originalEvent);
  _mergePlayerValue(payload, payload['value'], originalEvent);

  var event = originalEvent;
  if (event == 'getcurrenttime' || event == 'seeked') {
    event = 'timeupdate';
  } else if (event == 'getduration' || event == 'durationchange') {
    event = 'duration';
  }
  if (event.isEmpty) return null;

  final seconds = _asWholeSeconds(
    payload['seconds'] ?? payload['currentTime'] ?? payload['current_time'],
  );
  final duration = _asWholeSeconds(payload['duration']);
  payload['event'] = event;
  if (seconds != null) payload['seconds'] = seconds;
  if (duration != null) payload['duration'] = duration;
  return payload;
}

Object? _decodePlayerRaw(Object? raw) {
  if (raw is String) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    try {
      return _decodePlayerRaw(jsonDecode(trimmed));
    } catch (_) {
      return null;
    }
  }
  if (raw is Map) return raw;
  return null;
}

void _mergePlayerValue(
  Map<String, dynamic> payload,
  Object? nested,
  String event,
) {
  if (nested is Map) {
    payload.addAll(Map<String, dynamic>.from(nested));
    return;
  }
  if (nested is! num) return;
  if (event == 'timeupdate' ||
      event == 'getcurrenttime' ||
      event == 'seeked' ||
      event == 'ended') {
    payload.putIfAbsent('seconds', () => nested);
    return;
  }
  if (event == 'getduration' || event == 'durationchange') {
    payload.putIfAbsent('duration', () => nested);
  }
}

int? _asWholeSeconds(Object? value) {
  if (value is! num || value <= 0) return null;
  return value.round();
}
