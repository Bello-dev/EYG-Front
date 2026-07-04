import 'package:url_launcher/url_launcher.dart';

Future<bool> openLocalPdf(String localPath) async {
  final uri = Uri.tryParse(localPath);
  if (uri == null) return false;
  return launchUrl(uri, webOnlyWindowName: '_blank');
}
