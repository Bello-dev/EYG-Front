import 'dart:html' as html;

Future<String> downloadCertificate({
  required String url,
  required String filename,
  bool forSharing = false,
}) async {
  final anchor = html.AnchorElement(href: url)
    ..download = filename
    ..style.display = 'none';
  html.document.body?.children.add(anchor);
  anchor.click();
  anchor.remove();
  return url;
}
