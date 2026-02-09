import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mentor_her/core/network/api_client.dart';
import 'package:mentor_her/repositories/auth_repository.dart';
import 'package:mentor_her/repositories/mentor_repository.dart';
import 'package:mentor_her/services/storage_service.dart';

 

/// ============================================
/// SERVICE PROVIDERS
/// ============================================

/// Storage service provider
final storageServiceProvider = Provider<StorageService>((ref) {
  return StorageService();
});

/// API client provider
final apiClientProvider = Provider<ApiClient>((ref) {
  final storageService = ref.watch(storageServiceProvider);
  return ApiClient(
    storageService: storageService,
    enableLogging: true, // Set to false in production
  );
});

/// ============================================
/// REPOSITORY PROVIDERS
/// ============================================

/// Auth repository provider
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  final storageService = ref.watch(storageServiceProvider);
  return AuthRepository(apiClient: apiClient, storageService: storageService);
});

/// Mentor repository provider
final mentorRepositoryProvider = Provider<MentorRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return MentorRepository(apiClient: apiClient);
});

/// ============================================
/// AUTH STATE
/// ============================================

/// Auth state for the entire app
enum AppAuthState {
  initial,
  loading,
  authenticated,
  unauthenticated,
  needsProfileSetup,
}

/// Auth state notifier
class AuthStateNotifier extends StateNotifier<AppAuthState> {
  final AuthRepository _authRepository;
  final StorageService _storageService;

  AuthStateNotifier({
    required AuthRepository authRepository,
    required StorageService storageService,
  }) : _authRepository = authRepository,
       _storageService = storageService,
       super(AppAuthState.initial);

  /// Initialize auth state on app start
  Future<void> initialize() async {
    state = AppAuthState.loading;

    try {
      // Check if onboarding is complete
      final onboardingComplete = await _storageService.isOnboardingComplete();
      if (!onboardingComplete) {
        state = AppAuthState.unauthenticated;
        return;
      }

      // Check if authenticated
      final isAuthenticated = await _authRepository.isAuthenticated();
      if (!isAuthenticated) {
        state = AppAuthState.unauthenticated;
        return;
      }

      // Verify with backend
      final user = await _authRepository.getCurrentUser();
      if (user == null) {
        state = AppAuthState.unauthenticated;
      } else if (!user.profileComplete) {
        state = AppAuthState.needsProfileSetup;
      } else {
        state = AppAuthState.authenticated;
      }
    } catch (e) {
      state = AppAuthState.unauthenticated;
    }
  }

  /// Mark as authenticated
  void setAuthenticated() {
    state = AppAuthState.authenticated;
  }

  /// Mark as needs profile setup
  void setNeedsProfileSetup() {
    state = AppAuthState.needsProfileSetup;
  }

  /// Logout
  Future<void> logout() async {
    await _authRepository.logout();
    state = AppAuthState.unauthenticated;
  }
}

/// Auth state notifier provider
final authStateProvider =
    StateNotifierProvider<AuthStateNotifier, AppAuthState>((ref) {
      return AuthStateNotifier(
        authRepository: ref.watch(authRepositoryProvider),
        storageService: ref.watch(storageServiceProvider),
      );
    });
