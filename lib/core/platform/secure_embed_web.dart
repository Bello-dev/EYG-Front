import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

class _EmbedFrameBinding {
  _EmbedFrameBinding({required this.origin});

  web.HTMLIFrameElement? iframe;
  final String origin;
  // Process-wide bridge: closed only when the browser page is unloaded.
  // ignore: close_sinks
  final StreamController<Map<String, dynamic>> events =
      StreamController<Map<String, dynamic>>.broadcast();
}

final _embedFrames = <String, _EmbedFrameBinding>{};
var _messageBridgeInstalled = false;

Stream<Map<String, dynamic>> secureEmbedPlayerEvents(String viewType) {
  _installMessageBridge();
  return _embedFrames[viewType]?.events.stream ?? const Stream.empty();
}

void _installMessageBridge() {
  if (_messageBridgeInstalled) return;
  _messageBridgeInstalled = true;
  web.window.onMessage.listen((event) {
    final payload = _decodePlayerMessage(event.data);
    if (payload == null) return;

    for (final binding in _embedFrames.values) {
      if (event.origin != binding.origin ||
          event.source != binding.iframe?.contentWindow) {
        continue;
      }
      binding.events.add(payload);
    }
  });
}

Map<String, dynamic>? _decodePlayerMessage(JSAny? raw) {
  if (raw == null) return null;
  try {
    final value = raw.dartify();
    final Object? decoded = value is String ? jsonDecode(value) : value;
    if (decoded is! Map) return null;

    final payload = Map<String, dynamic>.from(decoded);
    final eventData = payload['data'];
    if (eventData is Map) {
      payload.addAll(Map<String, dynamic>.from(eventData));
    }
    return payload['event'] is String ? payload : null;
  } catch (_) {
    return null;
  }
}

String registerSecureIframe({
  required String url,
  required String title,
  String backgroundColor = '#050505',
  bool sandbox = true,
}) {
  _installMessageBridge();
  final viewType =
      'mentorher-secure-iframe-${DateTime.now().microsecondsSinceEpoch}';
  final binding = _EmbedFrameBinding(origin: Uri.parse(url).origin);
  _embedFrames[viewType] = binding;
  ui_web.platformViewRegistry.registerViewFactory(viewType, (int viewId) {
    final iframe = web.document.createElement('iframe') as web.HTMLIFrameElement
      ..src = url
      ..title = title
      ..allow =
          'autoplay; encrypted-media; fullscreen; picture-in-picture; '
          'web-share'
      ..referrerPolicy = 'strict-origin-when-cross-origin'
      ..setAttribute('allowfullscreen', 'true')
      ..setAttribute('webkitallowfullscreen', 'true');
    // Safari/WebKit still checks the legacy fullscreen attributes in addition
    // to the Permissions Policy declared through `allow`.
    iframe.style
      ..border = '0'
      ..width = '100%'
      ..height = '100%'
      ..display = 'block'
      ..backgroundColor = backgroundColor;
    if (sandbox) {
      iframe.setAttribute(
        'sandbox',
        'allow-scripts allow-same-origin allow-forms allow-presentation',
      );
    }
    binding.iframe = iframe;
    return iframe;
  });
  return viewType;
}

Widget buildSecureIframeView(String viewType) =>
    HtmlElementView(viewType: viewType);
