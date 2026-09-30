import 'package:flutter/widgets.dart';

Stream<Map<String, dynamic>> secureEmbedPlayerEvents(String viewType) =>
    const Stream.empty();

String registerSecureIframe({
  required String url,
  required String title,
  String backgroundColor = '#050505',
  bool sandbox = true,
}) => '';

Widget buildSecureIframeView(String viewType) => const SizedBox.shrink();
