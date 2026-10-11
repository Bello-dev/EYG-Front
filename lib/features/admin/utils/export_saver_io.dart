import 'dart:io';

import 'package:excel/excel.dart';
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

Future<String> saveOmunduImportTemplateXlsx() async {
  final dir = await getApplicationDocumentsDirectory();
  final excel = Excel.createExcel();
  final sheet = excel[excel.getDefaultSheet()!];
  const headers = [
    'nom',
    'prenom',
    'telephone_whatsapp',
    'role',
    'etablissement',
    'situation_scolaire',
    'notes',
  ];
  for (var col = 0; col < headers.length; col++) {
    sheet.cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: 0)).value = TextCellValue(headers[col]);
  }
  final bytes = excel.encode();
  final file = File('${dir.path}/template-import-omundu.xlsx');
  await file.writeAsBytes(bytes!);
  return file.path;
}
