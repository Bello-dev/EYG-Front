import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

String registerSecureIframe({
  required String url,
  required String title,
  String backgroundColor = '#050505',
  bool sandbox = true,
}) {
  final viewType =
      'mentorher-secure-iframe-${DateTime.now().microsecondsSinceEpoch}';
  ui_web.platformViewRegistry.registerViewFactory(viewType, (int viewId) {
    final iframe = web.document.createElement('iframe') as web.HTMLIFrameElement
      ..src = url
      ..title = title
      ..allow = 'autoplay; fullscreen; picture-in-picture'
      ..allowFullscreen = true
      ..referrerPolicy = 'strict-origin-when-cross-origin';
    iframe.style
      ..border = '0'
      ..width = '100%'
      ..height = '100%'
      ..display = 'block'
      ..backgroundColor = backgroundColor;
    if (sandbox) {
      iframe.setAttribute(
        'sandbox',
        'allow-scripts allow-same-origin allow-forms',
      );
    }
    return iframe;
  });
  return viewType;
}

Widget buildSecureIframeView(String viewType) =>
    HtmlElementView(viewType: viewType);
