import 'package:web/web.dart' as web;

Future<String> downloadCertificate({
  required String url,
  required String filename,
  bool forSharing = false,
}) async {
  if (forSharing) return url;

  final anchor = web.HTMLAnchorElement()
    ..href = url
    ..download = filename
    ..style.display = 'none';
  web.document.body?.append(anchor);
  anchor
    ..click()
    ..remove();
  return url;
}
