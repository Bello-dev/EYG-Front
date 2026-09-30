import 'package:flutter/widgets.dart';

/// iPhone and iPad browsers, including Chrome, need a real DOM iframe.
bool get usesDirectWebVideoEmbed => false;

Stream<Map<String, dynamic>> secureEmbedPlayerEvents(String viewType) =>
    const Stream.empty();

String mountDirectWebVideo({required String url, required String title}) => '';

void placeDirectWebVideo(
  String viewType, {
  required double left,
  required double top,
  required double width,
  required double height,
  required bool visible,
}) {}

void disposeDirectWebVideo(String viewType) {}

String registerSecureIframe({
  required String url,
  required String title,
  String backgroundColor = '#050505',
  bool sandbox = true,
}) => '';

Widget buildSecureIframeView(String viewType) => const SizedBox.shrink();
