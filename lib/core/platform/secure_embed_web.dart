import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

/// Chrome on iPhone reports CriOS, but the engine is still WebKit.
bool get usesDirectWebVideoEmbed {
  final userAgent = web.window.navigator.userAgent;
  if (RegExp('iPhone|iPad|iPod', caseSensitive: false).hasMatch(userAgent)) {
    return true;
  }
  return web.window.navigator.platform == 'MacIntel' &&
      web.window.navigator.maxTouchPoints > 1;
}

class _EmbedFrameBinding {
  _EmbedFrameBinding({required this.origin});

  web.HTMLIFrameElement? iframe;
  web.HTMLDivElement? host;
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

web.HTMLIFrameElement _createPlayerIframe({
  required String url,
  required String title,
  required String backgroundColor,
  required bool sandbox,
}) {
  final iframe = web.document.createElement('iframe') as web.HTMLIFrameElement
    ..title = title
    ..referrerPolicy = 'strict-origin-when-cross-origin'
    ..allow =
        'autoplay; encrypted-media; fullscreen; picture-in-picture; web-share'
    ..setAttribute('allowfullscreen', 'true')
    ..setAttribute('webkitallowfullscreen', 'true');
  // Set the referrer policy before src so the Bunny request is not sent
  // with the page's stricter policy.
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
  iframe.src = url;
  return iframe;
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
    final iframe = _createPlayerIframe(
      url: url,
      title: title,
      backgroundColor: backgroundColor,
      sandbox: sandbox,
    );
    binding.iframe = iframe;
    return iframe;
  });
  return viewType;
}

/// Real page-level iframe for iPhone browsers.
///
/// Flutter's embedded platform view stays black on iOS WebKit, including
/// Chrome. This frame sits above the canvas, only over the video rectangle.
String mountDirectWebVideo({required String url, required String title}) {
  _installMessageBridge();
  final viewType =
      'mentorher-direct-video-${DateTime.now().microsecondsSinceEpoch}';
  final binding = _EmbedFrameBinding(origin: Uri.parse(url).origin);
  final host = web.document.createElement('div') as web.HTMLDivElement;
  host.style
    ..position = 'fixed'
    ..left = '0'
    ..top = '0'
    ..width = '0'
    ..height = '0'
    ..zIndex = '2147483646'
    ..overflow = 'hidden'
    ..backgroundColor = '#050505'
    ..display = 'none';
  final iframe = _createPlayerIframe(
    url: url,
    title: title,
    backgroundColor: '#050505',
    sandbox: false,
  );
  host.append(iframe);
  web.document.body?.append(host);
  binding
    ..host = host
    ..iframe = iframe;
  _embedFrames[viewType] = binding;
  return viewType;
}

void placeDirectWebVideo(
  String viewType, {
  required double left,
  required double top,
  required double width,
  required double height,
  required bool visible,
}) {
  final host = _embedFrames[viewType]?.host;
  if (host == null) return;
  if (!visible || width < 8 || height < 8) {
    host.style.display = 'none';
    return;
  }
  web.document.body?.append(host);
  host.style
    ..display = 'block'
    ..left = '${left.round()}px'
    ..top = '${top.round()}px'
    ..width = '${width.round()}px'
    ..height = '${height.round()}px';
}

void disposeDirectWebVideo(String viewType) {
  final binding = _embedFrames.remove(viewType);
  binding?.host?.remove();
  binding?.iframe?.remove();
  binding?.events.close();
}

Widget buildSecureIframeView(String viewType) =>
    HtmlElementView(viewType: viewType);
