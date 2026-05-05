import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../repositories/auth_repository.dart';
import '../../repositories/core_repository.dart';
import '../../repositories/mentor_repository.dart';
import '../../repositories/notification_repository.dart';
import '../../repositories/report_repository.dart';
import '../../repositories/shop_repository.dart';
import '../../repositories/training_repository.dart';
import '../../services/storage_service.dart';
import '../auth/auth_session_manager.dart';
import '../config/env_config.dart';
import '../network/api_client.dart';

/// ============================================
/// SERVICE PROVIDERS
/// ============================================

/// Storage service provider (singleton)
final storageServiceProvider = Provider<StorageService>(
  (ref) => StorageService(),
);

/// API client provider (singleton, depends on storage)
final apiClientProvider = Provider<ApiClient>((ref) {
  final storageService = ref.watch(storageServiceProvider);
  return ApiClient(
    storageService: storageService,
    baseUrl: EnvConfig.apiBaseUrl,
    enableLogging: EnvConfig.enableLogging,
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

/// Training repository provider
final trainingRepositoryProvider = Provider<TrainingRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return TrainingRepository(apiClient: apiClient);
});

/// Report repository provider
final reportRepositoryProvider = Provider<ReportRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return ReportRepository(apiClient: apiClient);
});

/// Shop repository provider
final shopRepositoryProvider = Provider<ShopRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return ShopRepository(apiClient: apiClient);
});

/// Notification repository provider
final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return NotificationRepository(apiClient: apiClient);
});

/// Core repository provider (health check, version, quote)
final coreRepositoryProvider = Provider<CoreRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return CoreRepository(apiClient: apiClient);
});

/// ============================================
/// AUTH STATE
/// ============================================

/// Auth state for the entire app
enum AppAuthState {
  initial,
  loading,
  needsOnboarding,
  authenticated,
  unauthenticated,
  needsProfileSetup,
  banned,
}

/// Auth state notifier — manages global auth state
class AuthStateNotifier extends StateNotifier<AppAuthState> {
  AuthStateNotifier({
    required AuthRepository authRepository,
    required StorageService storageService,
  }) : _authRepository = authRepository,
       _storageService = storageService,
       super(AppAuthState.initial) {
    AuthSessionManager.instance.onSessionExpired = setUnauthenticated;
  }
  final AuthRepository _authRepository;
  final StorageService _storageService;

  /// Initialize auth state on app start
  Future<void> initialize() async {
    state = AppAuthState.loading;

    try {
      final onboardingComplete = await _storageService.isOnboardingComplete();
      if (!onboardingComplete) {
        state = AppAuthState.needsOnboarding;
        return;
      }

      final isAuthenticated = await _authRepository.isAuthenticated();
      if (!isAuthenticated) {
        state = AppAuthState.unauthenticated;
        return;
      }

      final isSessionValid = await _authRepository.isSessionValid();
      if (!isSessionValid) {
        await _authRepository.logout();
        state = AppAuthState.unauthenticated;
        return;
      }

      final user = await _authRepository.getCurrentUser();
      if (user == null) {
        state = AppAuthState.unauthenticated;
      } else if (user.isBanned) {
        state = AppAuthState.banned;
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

  /// Mark as banned
  void setBanned() {
    state = AppAuthState.banned;
  }

  /// Mark as unauthenticated immediately
  void setUnauthenticated() {
    state = AppAuthState.unauthenticated;
  }

  /// Logout
  Future<void> logout() async {
    await _authRepository.logout();
    state = AppAuthState.unauthenticated;
  }

  @override
  void dispose() {
    if (AuthSessionManager.instance.onSessionExpired == setUnauthenticated) {
      AuthSessionManager.instance.onSessionExpired = null;
    }
    super.dispose();
  }
}

/// Auth state notifier provider
final authStateProvider =
    StateNotifierProvider<AuthStateNotifier, AppAuthState>((ref) {
      final notifier = AuthStateNotifier(
        authRepository: ref.watch(authRepositoryProvider),
        storageService: ref.watch(storageServiceProvider),
      );

      notifier.initialize();
      return notifier;
    });
