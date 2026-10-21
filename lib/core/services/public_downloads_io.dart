import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'public_downloads_result.dart';

export 'public_downloads_result.dart';

const _channel = MethodChannel('org.educateyounggirls.omundu/downloads');

String _safeName(String filename) =>
    filename.replaceAll(RegExp('[^a-zA-Z0-9._-]'), '_');

/// Enregistre [bytes] dans le dossier Téléchargements du téléphone, puis l’ouvre
/// avec l’application par défaut (Android propose le choix s’il n’y en a pas).
Future<SavedDownload> saveBytesToDownloads({
  required List<int> bytes,
  required String filename,
  required String mimeType,
  bool open = true,
}) async {
  if (bytes.isEmpty) throw StateError(tr('common.download_empty'));
  final temp = File(
    '${(await getTemporaryDirectory()).path}/${_safeName(filename)}',
  );
  await temp.writeAsBytes(bytes, flush: true);
  return saveFileToDownloads(
    path: temp.path,
    filename: filename,
    mimeType: mimeType,
    open: open,
  );
}

/// Copie un fichier local dans Téléchargements et l’ouvre.
Future<SavedDownload> saveFileToDownloads({
  required String path,
  required String filename,
  required String mimeType,
  bool open = true,
}) async {
  final name = _safeName(filename);
  if (Platform.isAndroid) {
    final result = await _channel.invokeMapMethod<String, Object?>(
      'saveToDownloads',
      {'path': path, 'filename': name, 'mimeType': mimeType, 'open': open},
    );
    return SavedDownload(
      location:
          '${result?['location'] ?? '${tr('common.downloads_folder')}/Omundu/$name'}',
      opened: result?['opened'] == true,
    );
  }
  final dir =
      await getDownloadsDirectory() ?? await getApplicationDocumentsDirectory();
  await dir.create(recursive: true);
  final target = File('${dir.path}/$name');
  await File(path).copy(target.path);
  return SavedDownload(location: target.path, opened: false);
}
