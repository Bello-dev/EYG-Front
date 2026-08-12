import 'package:share_plus/share_plus.dart';

Future<void> shareCertificate({
  required String pathOrUrl,
  required String text,
}) async {
  await SharePlus.instance.share(
    ShareParams(files: [XFile(pathOrUrl)], text: text),
  );
}
