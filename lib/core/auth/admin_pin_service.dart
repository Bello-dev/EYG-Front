import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../di/service_locator.dart';
import '../network/api_endpoints.dart';
import 'admin_step_up_token_store.dart';

/// In-memory admin step-up token cache (TTL ~5 minutes from server).
class AdminPinService {
  AdminPinService(this._dio);

  final Dio _dio;

  static const stepUpHeader = 'X-Admin-Step-Up';

  /// Valid cached step-up token, or null if missing/expired.
  String? get cachedStepUpToken => AdminStepUpTokenStore.instance.validToken;

  void clearStepUp() {
    AdminStepUpTokenStore.instance.clear();
  }

  void _cacheStepUp(String token, DateTime expiresAt) {
    AdminStepUpTokenStore.instance.set(token, expiresAt);
  }

  /// Test helper to seed the in-memory step-up cache.
  void cacheStepUpForTest(String token, DateTime expiresAt) {
    cacheStepUpToken(token, expiresAt);
  }

  /// Cache a server-issued token after a successful PIN or passkey ceremony.
  void cacheStepUpToken(String token, DateTime expiresAt) {
    AdminStepUpTokenStore.instance.set(token, expiresAt);
  }

  Options optionsWithStepUp([Options? base]) {
    final token = cachedStepUpToken;
    if (token == null) {
      return base ?? Options();
    }
    final headers = <String, dynamic>{...?base?.headers, stepUpHeader: token};
    return (base ?? Options()).copyWith(headers: headers);
  }

  Future<AdminPinStatus> getStatus() async {
    final response = await _dio.get(ApiEndpoints.adminPinStatus);
    return AdminPinStatus.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  Future<AdminPinStatus> setupPin({
    required String pin,
    String? currentPin,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.adminPinSetup,
      data: {
        'pin': pin,
        if (currentPin != null && currentPin.isNotEmpty)
          'current_pin': currentPin,
      },
    );
    return AdminPinStatus.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  Future<String> verifyPin(String pin) async {
    final response = await _dio.post(
      ApiEndpoints.adminPinVerify,
      data: {'pin': pin},
    );
    final data = Map<String, dynamic>.from(response.data as Map);
    final token =
        (data['step_up_token'] ?? data['stepUpToken'])?.toString() ?? '';
    if (token.isEmpty) {
      throw StateError('Missing step-up token');
    }
    DateTime expiresAt;
    final rawExpires = data['expires_at'] ?? data['expiresAt'];
    if (rawExpires is String && rawExpires.isNotEmpty) {
      expiresAt = DateTime.parse(rawExpires).toLocal();
    } else {
      final seconds =
          (data['expires_in_seconds'] as num?)?.toInt() ??
          (data['expiresInSeconds'] as num?)?.toInt() ??
          300;
      expiresAt = DateTime.now().add(Duration(seconds: seconds));
    }
    _cacheStepUp(token, expiresAt);
    return token;
  }
}

class AdminPinStatus {
  const AdminPinStatus({
    required this.pinSet,
    required this.locked,
    this.lockedUntil,
  });

  factory AdminPinStatus.fromJson(Map<String, dynamic> json) => AdminPinStatus(
    pinSet: json['pin_set'] == true || json['pinSet'] == true,
    locked: json['locked'] == true,
    lockedUntil: () {
      final raw = json['locked_until'] ?? json['lockedUntil'];
      return raw is String ? DateTime.tryParse(raw)?.toLocal() : null;
    }(),
  );

  final bool pinSet;
  final bool locked;
  final DateTime? lockedUntil;
}

/// True when [pin] is exactly 4 digits.
bool isValidAdminPin(String pin) =>
    pin.length == 4 && RegExp(r'^\d{4}$').hasMatch(pin);

final adminPinServiceProvider = Provider<AdminPinService>((ref) {
  final dio = ref.watch(apiClientProvider).dio;
  return AdminPinService(dio);
});
