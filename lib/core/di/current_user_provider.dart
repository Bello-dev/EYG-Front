import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/auth/model/user_model.dart';
import 'service_locator.dart';

/// Current user provider
///
/// Fetches the authenticated user from the backend.
/// Handles caching and state automatically via Riverpod.
final currentUserProvider = FutureProvider<UserModel?>((ref) async {
  final authRepository = ref.watch(authRepositoryProvider);
  return authRepository.getCurrentUser();
});
