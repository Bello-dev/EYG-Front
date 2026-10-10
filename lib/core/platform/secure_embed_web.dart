import 'dart:async';
import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';
import 'package:omundu/features/trainning/widgets/bunny_player_embed_html.dart';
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
  Timer? poll;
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
    return normalizeBunnyPlayerPayload(raw.dartify());
  } catch (_) {
    return null;
  }
}

void _postPlayerCommand(
  web.HTMLIFrameElement iframe, {
  required String method,
  String? value,
}) {
  final window = iframe.contentWindow;
  if (window == null) return;
  window.postMessage(
    BunnyPlayerEmbedHtml.playerJsCommand(method: method, value: value).toJS,
    '*'.toJS,
  );
}

void _armPlayerBridge(
  web.HTMLIFrameElement iframe,
  _EmbedFrameBinding binding,
) {
  void subscribe() {
    for (final event in BunnyPlayerEmbedHtml.playerJsEvents) {
      _postPlayerCommand(iframe, method: 'addEventListener', value: event);
    }
    _postPlayerCommand(iframe, method: 'getDuration');
    _postPlayerCommand(iframe, method: 'getCurrentTime');
  }

  iframe.onLoad.listen((_) => subscribe());
  binding.poll?.cancel();
  binding.poll = Timer.periodic(const Duration(seconds: 1), (_) {
    _postPlayerCommand(iframe, method: 'getCurrentTime');
    _postPlayerCommand(iframe, method: 'getDuration');
  });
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
    ..setAttribute('webkitallowfullscreen', 'true')
    ..setAttribute('playsinline', 'true');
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

void _bindCreatedIframe(
  web.HTMLIFrameElement iframe,
  _EmbedFrameBinding binding,
) {
  binding.iframe = iframe;
  _armPlayerBridge(iframe, binding);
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
    _bindCreatedIframe(iframe, binding);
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
  binding.host = host;
  _bindCreatedIframe(iframe, binding);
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
  final viewport = web.window.visualViewport;
  final offsetLeft = viewport?.offsetLeft ?? 0;
  final offsetTop = viewport?.offsetTop ?? 0;
  host.style
    ..display = 'block'
    ..left = '${(left + offsetLeft).round()}px'
    ..top = '${(top + offsetTop).round()}px'
    ..width = '${width.round()}px'
    ..height = '${height.round()}px';
}

void disposeDirectWebVideo(String viewType) {
  final binding = _embedFrames.remove(viewType);
  binding?.poll?.cancel();
  binding?.host?.remove();
  binding?.iframe?.remove();
  binding?.events.close();
}

Widget buildSecureIframeView(String viewType) =>
    HtmlElementView(viewType: viewType);
