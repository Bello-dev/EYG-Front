import 'package:easy_localization/easy_localization.dart';

import 'public_downloads_result.dart';

export 'public_downloads_result.dart';

Future<SavedDownload> saveBytesToDownloads({
  required List<int> bytes,
  required String filename,
  required String mimeType,
  bool open = true,
}) => throw UnsupportedError(tr('common.download_unavailable'));

Future<SavedDownload> saveFileToDownloads({
  required String path,
  required String filename,
  required String mimeType,
  bool open = true,
}) => throw UnsupportedError(tr('common.download_unavailable'));
