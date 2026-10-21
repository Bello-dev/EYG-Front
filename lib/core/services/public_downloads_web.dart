import 'dart:js_interop';
import 'dart:typed_data';

import 'package:easy_localization/easy_localization.dart';
import 'package:web/web.dart' as web;

import 'public_downloads_result.dart';

export 'public_downloads_result.dart';

/// Le navigateur télécharge le fichier dans son dossier Téléchargements.
Future<SavedDownload> saveBytesToDownloads({
  required List<int> bytes,
  required String filename,
  required String mimeType,
  bool open = true,
}) async {
  final blob = web.Blob(
    [Uint8List.fromList(bytes).toJS].toJS,
    web.BlobPropertyBag(type: mimeType),
  );
  final url = web.URL.createObjectURL(blob);
  final anchor = web.HTMLAnchorElement()
    ..href = url
    ..download = filename
    ..style.display = 'none';
  web.document.body?.append(anchor);
  anchor
    ..click()
    ..remove();
  Future<void>.delayed(
    const Duration(seconds: 30),
    () => web.URL.revokeObjectURL(url),
  );
  return SavedDownload(
    location: '${tr('common.downloads_folder')}/$filename',
    opened: false,
  );
}

Future<SavedDownload> saveFileToDownloads({
  required String path,
  required String filename,
  required String mimeType,
  bool open = true,
}) async {
  final anchor = web.HTMLAnchorElement()
    ..href = path
    ..download = filename
    ..style.display = 'none';
  web.document.body?.append(anchor);
  anchor
    ..click()
    ..remove();
  return SavedDownload(
    location: '${tr('common.downloads_folder')}/$filename',
    opened: false,
  );
}
