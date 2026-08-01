import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../di/service_locator.dart';
import '../network/api_endpoints.dart';

/// In-memory admin step-up token cache (TTL ~5 minutes from server).
class AdminPinService {
  AdminPinService(this._dio);

  final Dio _dio;

  String? _stepUpToken;
  DateTime? _stepUpExpiresAt;

  static const stepUpHeader = 'X-Admin-Step-Up';

  /// Valid cached step-up token, or null if missing/expired.
  String? get cachedStepUpToken {
    final token = _stepUpToken;
    final expires = _stepUpExpiresAt;
    if (token == null || expires == null) return null;
    if (DateTime.now().isAfter(expires)) {
      clearStepUp();
      return null;
    }
    return token;
  }

  void clearStepUp() {
    _stepUpToken = null;
    _stepUpExpiresAt = null;
  }

  void _cacheStepUp(String token, DateTime expiresAt) {
    _stepUpToken = token;
    // Refresh a few seconds early to avoid racing the server TTL.
    _stepUpExpiresAt = expiresAt.subtract(const Duration(seconds: 15));
  }

  /// Test helper to seed the in-memory step-up cache.
  void cacheStepUpForTest(String token, DateTime expiresAt) {
    _stepUpToken = token;
    _stepUpExpiresAt = expiresAt;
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
    final token = data['step_up_token'] as String? ?? '';
    if (token.isEmpty) {
      throw StateError('Missing step-up token');
    }
    DateTime expiresAt;
    final rawExpires = data['expires_at'];
    if (rawExpires is String && rawExpires.isNotEmpty) {
      expiresAt = DateTime.parse(rawExpires).toLocal();
    } else {
      final seconds = (data['expires_in_seconds'] as num?)?.toInt() ?? 300;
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
    pinSet: json['pin_set'] == true,
    locked: json['locked'] == true,
    lockedUntil: json['locked_until'] is String
        ? DateTime.tryParse(json['locked_until'] as String)?.toLocal()
        : null,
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
