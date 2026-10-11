Future<String> saveCsvExport({
  required String type,
  required List<int> bytes,
}) async => 'mentorher_$type.csv';

Future<String> saveOmunduImportTemplateXlsx() async => 'template-import-omundu.xlsx';
