import 'admin_passkey_platform_stub.dart'
    if (dart.library.html) 'admin_passkey_platform_web.dart';

/// Browser WebAuthn helpers (web only). Stub elsewhere.
abstract final class AdminPasskeyPlatform {
  static bool get isSupported => adminPasskeyPlatformIsSupported();

  static Future<Map<String, dynamic>> create(
    Map<String, dynamic> options,
  ) =>
      adminPasskeyPlatformCreate(options);

  static Future<Map<String, dynamic>> get(
    Map<String, dynamic> options,
  ) =>
      adminPasskeyPlatformGet(options);
}
