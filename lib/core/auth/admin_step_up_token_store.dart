/// Process-local storage for the short-lived admin elevation proof.
///
/// It is intentionally never persisted. A new app session must authenticate
/// the administrator again before sending sensitive mutations.
class AdminStepUpTokenStore {
  AdminStepUpTokenStore._();

  static final instance = AdminStepUpTokenStore._();

  String? _token;
  DateTime? _expiresAt;

  String? get validToken {
    final token = _token;
    final expiresAt = _expiresAt;
    if (token == null || expiresAt == null) return null;
    if (!DateTime.now().isBefore(expiresAt)) {
      clear();
      return null;
    }
    return token;
  }

  void set(String token, DateTime expiresAt) {
    _token = token;
    _expiresAt = expiresAt.subtract(const Duration(seconds: 15));
  }

  void clear() {
    _token = null;
    _expiresAt = null;
  }
}
