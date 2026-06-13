import 'package:drift/drift.dart';

QueryExecutor openConnection() => LazyDatabase(() async {
  throw UnsupportedError('Local database is not available on web builds.');
});
