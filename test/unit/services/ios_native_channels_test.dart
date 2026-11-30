import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omundu/core/platform/exam_screen_guard_io.dart';
import 'package:omundu/core/services/public_downloads_io.dart';
import 'package:omundu/features/trainning/services/pdf_download_open_io.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const guard = MethodChannel('org.educateyounggirls.omundu/exam_screen_guard');
  const pdf = MethodChannel('org.educateyounggirls.omundu/pdf');
  const downloads = MethodChannel('org.educateyounggirls.omundu/downloads');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.iOS);
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    for (final channel in [guard, pdf, downloads]) {
      messenger.setMockMethodCallHandler(channel, null);
    }
  });

  test(
    'optional iOS privacy guard cannot prevent startup when missing',
    () async {
      await disableExamScreenGuard();
    },
  );

  test('iOS guard enable and disable use the native Omundu channel', () async {
    final methods = <String>[];
    messenger.setMockMethodCallHandler(guard, (call) async {
      methods.add(call.method);
      return null;
    });
    await enableExamScreenGuard();
    await disableExamScreenGuard();
    expect(methods, ['enable', 'disable']);
  });

  test('Android privacy errors still propagate', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await expectLater(
      disableExamScreenGuard(),
      throwsA(isA<MissingPluginException>()),
    );
  });

  test('iOS PDF opening uses Quick Look channel for a local file', () async {
    final directory = await Directory.systemTemp.createTemp('omundu-pdf-test');
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}/certificate.pdf');
    await file.writeAsString('%PDF-test');
    messenger.setMockMethodCallHandler(pdf, (call) async {
      expect(call.method, 'openFile');
      expect((call.arguments as Map)['path'], file.path);
      return true;
    });
    expect(await openLocalPdf(file.path), isTrue);
    expect(await openLocalPdf('${directory.path}/missing.pdf'), isFalse);
  });

  test(
    'iOS exports through Files and reports only the native result',
    () async {
      messenger.setMockMethodCallHandler(downloads, (call) async {
        expect(call.method, 'saveToDownloads');
        expect((call.arguments as Map)['filename'], 'certificate.pdf');
        return {'location': 'certificate.pdf', 'opened': false};
      });
      final saved = await saveFileToDownloads(
        path: '/app/cache/file',
        filename: 'certificate.pdf',
        mimeType: 'application/pdf',
      );
      expect(saved.location, 'certificate.pdf');
      expect(saved.opened, isFalse);
    },
  );

  test('cancelled export is not a successful download', () async {
    messenger.setMockMethodCallHandler(downloads, (_) async {
      throw PlatformException(code: 'export_cancelled');
    });
    await expectLater(
      saveFileToDownloads(
        path: '/app/cache/file',
        filename: 'x.pdf',
        mimeType: 'application/pdf',
      ),
      throwsA(isA<DownloadCancelledException>()),
    );
  });
}
