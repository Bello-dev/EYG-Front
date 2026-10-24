import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:omundu/core/network/api_client.dart';
import 'package:omundu/core/services/application_realtime.dart';
import 'package:omundu/services/storage_service.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class _Client extends Mock implements ApiClient {}

class _Storage extends Mock implements StorageService {}

class _Socket extends Mock implements WebSocketChannel {}

class _Sink extends Mock implements WebSocketSink {}

void main() {
  test(
    'application events and import use one connection; logout closes it',
    () async {
      final client = _Client();
      final storage = _Storage();
      final socket = _Socket();
      final sink = _Sink();
      final incoming = StreamController<dynamic>();
      final sent = <Map<String, dynamic>>[];
      when(() => client.get<dynamic>('/auth/me/')).thenAnswer(
        (_) async => Response(data: {}, requestOptions: RequestOptions()),
      );
      when(
        () => client.dio,
      ).thenReturn(Dio(BaseOptions(baseUrl: 'https://example.org/api')));
      when(storage.getAccessToken).thenAnswer((_) async => 'private-token');
      when(() => socket.ready).thenAnswer((_) async {});
      when(() => socket.sink).thenReturn(sink);
      when(() => socket.stream).thenAnswer((_) => incoming.stream);
      when(() => sink.add(any())).thenAnswer((call) {
        sent.add(
          Map<String, dynamic>.from(
            jsonDecode(call.positionalArguments.single as String) as Map,
          ),
        );
      });
      when(sink.close).thenAnswer((_) => incoming.close());
      var connections = 0;
      final service = ApplicationRealtime(
        client,
        storage,
        connect: (uri) {
          connections++;
          expect(uri.scheme, 'wss');
          expect(uri.host, 'example.org');
          expect(uri.path, '/api/realtime/');
          expect(uri.queryParameters, isEmpty);
          return socket;
        },
      );
      final events = <Map<String, dynamic>>[];
      final subscription = service.events.listen(events.add);
      final rows = <Map<String, dynamic>>[];
      final imports = service.watchImport('job', 0, '').listen(rows.add);
      service
        ..start()
        ..start();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(connections, 1);
      expect(sent.single['action'], 'authenticate');
      incoming.add(jsonEncode({'type': 'ready'}));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(sent.last['action'], 'subscribe');
      incoming
        ..add(
          jsonEncode({
            'type': 'changed',
            'topics': ['notifications'],
          }),
        )
        ..add(
          jsonEncode({
            'type': 'snapshot',
            'data': {'id': 'job', 'page': 0, 'filter': ''},
          }),
        );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(rows, hasLength(1));
      expect(events.where((event) => event['type'] == 'changed'), hasLength(1));
      await imports.cancel();
      expect(sent.last['action'], 'unsubscribe');
      expect(connections, 1);
      service.stop();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await subscription.cancel();
      service.dispose();
    },
  );
}
