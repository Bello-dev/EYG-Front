import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:omundu/core/services/ios_store_update.dart';

class _MockDio extends Mock implements Dio {}

Map<String, Object> _lookup(
  String version, {
  String bundle = 'org.educateyounggirls.omundu',
}) => {
  'results': [
    {'trackId': 12345, 'version': version, 'bundleId': bundle},
  ],
};

void main() {
  setUpAll(() => registerFallbackValue(Options()));

  test(
    'parses the Apple lookup body regardless of its JSON content type',
    () async {
      final client = _MockDio();
      when(
        () => client.get<String>(
          any(),
          queryParameters: any(named: 'queryParameters'),
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) async => Response<String>(
          requestOptions: RequestOptions(path: '/lookup'),
          data: jsonEncode(_lookup('2.1.0')),
        ),
      );
      final result = await checkIosStoreUpdate(
        appId: '12345',
        currentVersion: '2.0.1',
        client: client,
      );
      expect(result.updateAvailable, isTrue);
      final options =
          verify(
                () => client.get<String>(
                  'https://itunes.apple.com/lookup',
                  queryParameters: {'id': '12345'},
                  options: captureAny(named: 'options'),
                ),
              ).captured.single
              as Options;
      expect(options.responseType, ResponseType.plain);
    },
  );

  test(
    'no configured App Store ID means no network request or update',
    () async {
      final result = await checkIosStoreUpdate(
        appId: '',
        currentVersion: '2.0.1',
      );
      expect(result.updateAvailable, isFalse);
    },
  );

  test('only a newer public version of this app offers an Apple link', () {
    final result = iosUpdateFromLookup(
      _lookup('2.0.10'),
      appId: '12345',
      currentVersion: '2.0.9',
    );
    expect(result.updateAvailable, isTrue);
    expect(result.isMandatory, isFalse);
    expect(result.downloadUrl, 'https://apps.apple.com/app/id12345');
  });

  test('ignores unavailable, wrong, invalid, equal and older releases', () {
    for (final data in [
      <String, dynamic>{'results': []},
      _lookup('2.1', bundle: 'other.app'),
      _lookup('2.0.1'),
      _lookup('2.0.1.0'),
      _lookup('1.9'),
      _lookup('invalid'),
    ]) {
      expect(
        iosUpdateFromLookup(
          data,
          appId: '12345',
          currentVersion: '2.0.1',
        ).updateAvailable,
        isFalse,
      );
    }
    expect(
      iosUpdateFromLookup(
        _lookup('3.0'),
        appId: '999',
        currentVersion: '2.0.1',
      ).updateAvailable,
      isFalse,
    );
  });
}
