import 'dart:convert';
import 'dart:js_interop';

@JS('JSON.parse')
external JSAny _jsonParse(String text);

@JS('JSON.stringify')
external String _jsonStringify(JSAny? value);

@JS('mentorHerWebAuthn')
external MentorHerWebAuthnBridge? get _bridge;

extension type MentorHerWebAuthnBridge(JSObject _) implements JSObject {
  external bool isSupported();
  external JSPromise<JSAny?> create(JSAny options);
  external JSPromise<JSAny?> get(JSAny options);
}

bool adminPasskeyPlatformIsSupported() {
  final bridge = _bridge;
  if (bridge == null) return false;
  try {
    return bridge.isSupported();
  } catch (_) {
    return false;
  }
}

Future<Map<String, dynamic>> adminPasskeyPlatformCreate(
  Map<String, dynamic> options,
) async {
  final bridge = _bridge;
  if (bridge == null) {
    throw StateError('WebAuthn bridge not loaded');
  }
  final result = await bridge.create(_jsonParse(jsonEncode(options))).toDart;
  return _asStringKeyedMap(jsonDecode(_jsonStringify(result)));
}

Future<Map<String, dynamic>> adminPasskeyPlatformGet(
  Map<String, dynamic> options,
) async {
  final bridge = _bridge;
  if (bridge == null) {
    throw StateError('WebAuthn bridge not loaded');
  }
  final result = await bridge.get(_jsonParse(jsonEncode(options))).toDart;
  return _asStringKeyedMap(jsonDecode(_jsonStringify(result)));
}

Map<String, dynamic> _asStringKeyedMap(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map((key, dynamic v) => MapEntry(key.toString(), v));
  }
  throw StateError('Unexpected WebAuthn credential payload');
}
