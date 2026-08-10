import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../di/service_locator.dart';
import '../network/api_endpoints.dart';
import 'admin_passkey_platform.dart';
import 'admin_pin_service.dart';

/// Admin WebAuthn passkey API + browser ceremony for web unlock.
class AdminPasskeyService {
  AdminPasskeyService(this._dio, this._pinService);

  final Dio _dio;
  final AdminPinService _pinService;

  bool get isPlatformSupported => kIsWeb && AdminPasskeyPlatform.isSupported;

  Future<AdminPasskeyStatus> getStatus() async {
    final response = await _dio.get(ApiEndpoints.adminPasskeyStatus);
    return AdminPasskeyStatus.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  /// Register a new passkey. When an admin PIN is already set, [stepUpToken]
  /// (or a cached one) must be provided — the server enforces step-up.
  Future<AdminPasskeyStatus> register({
    String name = '',
    String? stepUpToken,
  }) async {
    final options = _stepUpOptions(stepUpToken);
    final begin = await _dio.post(
      ApiEndpoints.adminPasskeyRegisterBegin,
      options: options,
    );
    final creationOptions = Map<String, dynamic>.from(begin.data as Map);
    final credential = await AdminPasskeyPlatform.create(creationOptions);
    final complete = await _dio.post(
      ApiEndpoints.adminPasskeyRegisterComplete,
      data: {'credential': credential, if (name.isNotEmpty) 'name': name},
      options: options,
    );
    return AdminPasskeyStatus.fromJson(
      Map<String, dynamic>.from(complete.data as Map),
    );
  }

  Future<String> authenticate() async {
    final begin = await _dio.post(ApiEndpoints.adminPasskeyAuthenticateBegin);
    final options = Map<String, dynamic>.from(begin.data as Map);
    final credential = await AdminPasskeyPlatform.get(options);
    final complete = await _dio.post(
      ApiEndpoints.adminPasskeyAuthenticateComplete,
      data: {'credential': credential},
    );
    final data = Map<String, dynamic>.from(complete.data as Map);
    final token =
        (data['step_up_token'] ?? data['stepUpToken'])?.toString() ?? '';
    if (token.isEmpty) throw StateError('Missing admin step-up token');
    final rawExpires = data['expires_at'] ?? data['expiresAt'];
    final expiresAt = rawExpires is String && rawExpires.isNotEmpty
        ? DateTime.parse(rawExpires).toLocal()
        : DateTime.now().add(
            Duration(
              seconds:
                  (data['expires_in_seconds'] ??
                          data['expiresInSeconds'] ??
                          300)
                      as int,
            ),
          );
    _pinService.cacheStepUpToken(token, expiresAt);
    return token;
  }

  /// Wipe all passkeys for recovery (always requires PIN step-up).
  Future<AdminPasskeyStatus> revokeAll({String? stepUpToken}) async {
    final response = await _dio.post(
      ApiEndpoints.adminPasskeyRevokeAll,
      options: _stepUpOptions(stepUpToken),
    );
    return AdminPasskeyStatus.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  Options _stepUpOptions(String? stepUpToken) {
    final token = stepUpToken ?? _pinService.cachedStepUpToken;
    if (token == null || token.isEmpty) {
      return _pinService.optionsWithStepUp();
    }
    return Options(headers: {AdminPinService.stepUpHeader: token});
  }
}

class AdminPasskeyStatus {
  const AdminPasskeyStatus({required this.hasPasskey, required this.count});

  factory AdminPasskeyStatus.fromJson(Map<String, dynamic> json) =>
      AdminPasskeyStatus(
        hasPasskey: _truthy(_pick(json, const ['has_passkey', 'hasPasskey'])),
        count: _asInt(_pick(json, const ['count'])),
      );

  final bool hasPasskey;
  final int count;
}

Object? _pick(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    if (json.containsKey(key) && json[key] != null) return json[key];
  }
  return null;
}

bool _truthy(Object? value) => value == true || value == 'true' || value == 1;

int _asInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse('$value') ?? 0;
}

final adminPasskeyServiceProvider = Provider<AdminPasskeyService>((ref) {
  final dio = ref.watch(apiClientProvider).dio;
  final pin = ref.watch(adminPinServiceProvider);
  return AdminPasskeyService(dio, pin);
});
