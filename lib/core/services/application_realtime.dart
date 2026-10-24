import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../../services/storage_service.dart';
import '../di/service_locator.dart';
import '../network/api_client.dart';

final applicationRealtimeProvider = Provider<ApplicationRealtime>((ref) {
  final service = ApplicationRealtime(
    ref.read(apiClientProvider),
    ref.read(storageServiceProvider),
  );
  ref.onDispose(service.dispose);
  return service;
});

/// One socket per app session; import subscriptions share the same transport.
class ApplicationRealtime {
  ApplicationRealtime(
    this.client,
    this.storage, {
    WebSocketChannel Function(Uri)? connect,
  }) : _open = connect ?? WebSocketChannel.connect;
  final WebSocketChannel Function(Uri) _open;
  final ApiClient client;
  final StorageService storage;
  final _events = StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get events => _events.stream;
  WebSocketChannel? _channel;
  Map<String, dynamic>? _import;
  Timer? _retry;
  bool _active = false;
  bool _connecting = false;
  bool _ready = false;
  bool _disposed = false;
  int _generation = 0;
  int _delay = 2;

  void start() {
    if (_disposed || _active) return;
    _active = true;
    unawaited(_connect());
  }

  void stop() {
    _active = false;
    _ready = false;
    _generation++;
    _retry?.cancel();
    _import = null;
    final socket = _channel;
    _channel = null;
    unawaited(_close(socket));
  }

  void reconnect() {
    if (!_active) return;
    final request = _import;
    stop();
    _import = request;
    start();
  }

  Stream<Map<String, dynamic>> watchImport(String id, int page, String status) {
    final request = <String, dynamic>{
      'action': 'subscribe',
      'topic': 'import',
      'id': id,
      'page': page,
      'status': status,
    };
    // Closed by the owner cancelling its single stream subscription.
    // ignore: close_sinks
    late StreamController<Map<String, dynamic>> output;
    StreamSubscription<Map<String, dynamic>>? listener;
    output = StreamController(
      onListen: () {
        _import = request;
        listener = events.listen((event) {
          if (event['type'] == 'disconnected') {
            output.addError(StateError('Realtime disconnected'));
          } else if (event['type'] == 'snapshot') {
            final data = Map<String, dynamic>.from(event['data'] as Map);
            if (data['id'] == id &&
                data['filter'] == status &&
                data['page'] == page) {
              output.add(data);
            }
          }
        });
        if (_ready) _send(request);
      },
      onCancel: () {
        unawaited(listener?.cancel());
        if (identical(_import, request)) {
          _import = null;
          if (_ready) _send({'action': 'unsubscribe', 'topic': 'import'});
        }
      },
    );
    return output.stream;
  }

  void _send(Map<String, dynamic> message) =>
      _channel?.sink.add(jsonEncode(message));

  Future<void> _connect() async {
    if (!_active || _disposed || _connecting) return;
    _connecting = true;
    final generation = _generation;
    WebSocketChannel? socket;
    try {
      await client.get<dynamic>('/auth/me/');
      final token = await storage.getAccessToken();
      if (!_active || generation != _generation || token == null) return;
      final api = Uri.parse(client.dio.options.baseUrl);
      socket = _open(
        api.replace(
          scheme: api.scheme == 'https' ? 'wss' : 'ws',
          path: '${api.path.replaceAll(RegExp(r'/$'), '')}/realtime/',
          query: '',
        ),
      );
      _channel = socket;
      await socket.ready.timeout(const Duration(seconds: 10));
      if (!_active || generation != _generation) return;
      socket.sink.add(jsonEncode({'action': 'authenticate', 'token': token}));
      await for (final message in socket.stream.timeout(
        const Duration(seconds: 45),
      )) {
        if (!_active || generation != _generation) break;
        final event = Map<String, dynamic>.from(
          jsonDecode(message as String) as Map,
        );
        if (event['type'] == 'ready') {
          _ready = true;
          _delay = 2;
          if (_import != null) _send(_import!);
        }
        _events.add(event);
      }
    } on Object {
      // Offline operation continues using the existing repositories and caches.
    } finally {
      await _close(socket);
      _connecting = false;
      if (!_disposed && _active) {
        _ready = false;
        _events.add({'type': 'disconnected'});
        _retry = Timer(Duration(seconds: _delay), _connect);
        _delay = (_delay * 2).clamp(2, 30);
      }
    }
  }

  Future<void> _close(WebSocketChannel? socket) async {
    try {
      await socket?.sink.close().timeout(const Duration(seconds: 2));
    } on Object {
      /* A failed handshake must not block reconnection. */
    }
  }

  void dispose() {
    _disposed = true;
    stop();
    unawaited(_events.close());
  }
}
