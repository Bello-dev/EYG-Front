import 'dart:io';

import 'package:path_provider/path_provider.dart';

Future<String> saveCsvExport({
  required String type,
  required List<int> bytes,
}) async {
  final dir = await getApplicationDocumentsDirectory();
  final file = File('${dir.path}/mentorher_$type.csv');
  await file.writeAsBytes(bytes);
  return file.path;
}
