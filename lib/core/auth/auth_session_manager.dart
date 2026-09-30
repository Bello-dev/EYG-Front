import 'package:flutter/foundation.dart';

/// Lightweight global bridge for auth session expiration events.
class AuthSessionManager {
  AuthSessionManager._();

  static final AuthSessionManager instance = AuthSessionManager._();

  VoidCallback? onSessionExpired;

  void notifySessionExpired() {
    onSessionExpired?.call();
  }
}
