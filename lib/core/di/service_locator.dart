import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/model/user_model.dart';
import '../../repositories/auth_repository.dart';
import '../../repositories/core_repository.dart';
import '../../repositories/mentor_repository.dart';
import '../../repositories/notification_repository.dart';
import '../../repositories/report_repository.dart';
import '../../repositories/shop_repository.dart';
import '../../repositories/training_repository.dart';
import '../../services/media_cache_service.dart';
import '../../services/storage_service.dart';
import '../../services/sync_service.dart';
import '../auth/auth_session_manager.dart';
import '../config/env_config.dart';
import '../database/app_database.dart';
import '../logging/app_logger.dart';
import '../network/api_client.dart';

/// ============================================
/// SERVICE PROVIDERS
/// ============================================

/// Storage service provider (singleton)
final storageServiceProvider = Provider<StorageService>(
  (ref) => StorageService(),
);

/// Local app database provider (singleton)
final offlineCacheReadyProvider = FutureProvider<bool>((ref) async {
  final database = ref.watch(appDatabaseProvider);
  if (database == null) return false;
  final courses = await database.getCachedCourses();
  return courses.isNotEmpty;
});

final appDatabaseProvider = Provider<AppDatabase?>((ref) {
  if (kIsWeb) return null;
  final database = AppDatabase();
  ref.onDispose(database.close);
  return database;
});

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
  return AuthRepository(
    apiClient: apiClient,
    storageService: storageService,
    database: ref.watch(appDatabaseProvider),
  );
});

/// Mentor repository provider
final mentorRepositoryProvider = Provider<MentorRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return MentorRepository(apiClient: apiClient);
});

/// Training repository provider
final trainingRepositoryProvider = Provider<TrainingRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return TrainingRepository(
    apiClient: apiClient,
    database: ref.watch(appDatabaseProvider),
  );
});

/// Offline sync service provider.
final syncServiceProvider = Provider<SyncService>((ref) {
  final service = SyncService(
    database: ref.watch(appDatabaseProvider),
    apiClient: ref.watch(apiClientProvider),
  )..startListening();
  unawaited(service.syncWhenOnline());
  ref.onDispose(service.dispose);
  return service;
});

final mediaCacheServiceProvider = Provider<MediaCacheService>(
  (ref) => MediaCacheService(database: ref.watch(appDatabaseProvider)),
);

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
    required MediaCacheService mediaCacheService,
    this.startupOperationTimeout = const Duration(seconds: 8),
  }) : _authRepository = authRepository,
       _storageService = storageService,
       _mediaCacheService = mediaCacheService,
       super(AppAuthState.initial) {
    AuthSessionManager.instance.onSessionExpired = setUnauthenticated;
  }
  final AuthRepository _authRepository;
  final StorageService _storageService;
  final MediaCacheService _mediaCacheService;
  final Duration startupOperationTimeout;
  Future<void> Function()? _beforeExplicitLogout;

  void setBeforeExplicitLogout(Future<void> Function() handler) {
    _beforeExplicitLogout = handler;
  }

  /// Initialize auth state on app start
  Future<void> initialize() async {
    state = AppAuthState.loading;

    try {
      final onboardingComplete = await _storageService
          .isOnboardingComplete()
          .timeout(startupOperationTimeout);
      if (!onboardingComplete) {
        state = AppAuthState.needsOnboarding;
        return;
      }

      final isAuthenticated = await _authRepository.isAuthenticated().timeout(
        startupOperationTimeout,
      );
      if (!isAuthenticated) {
        state = AppAuthState.unauthenticated;
        return;
      }

      final cachedUser = await _authRepository.getCachedCurrentUser().timeout(
        startupOperationTimeout,
      );
      final user =
          cachedUser ??
          await _authRepository.getCurrentUser().timeout(
            startupOperationTimeout,
          );
      if (user == null) {
        state = AppAuthState.unauthenticated;
      } else if (user.isBanned) {
        state = AppAuthState.banned;
      } else if (!user.profileComplete) {
        state = AppAuthState.needsProfileSetup;
      } else {
        state = AppAuthState.authenticated;
      }
    } catch (e, stackTrace) {
      AppLogger.w(
        'Auth startup check failed; trying cached session',
        e,
        stackTrace,
      );
      UserModel? cachedUser;
      try {
        cachedUser = await _authRepository.getCachedCurrentUser().timeout(
          startupOperationTimeout,
        );
      } catch (cacheError, cacheStackTrace) {
        AppLogger.w(
          'Cached auth lookup timed out or failed during startup',
          cacheError,
          cacheStackTrace,
        );
      }
      if (cachedUser != null) {
        state = cachedUser.isBanned
            ? AppAuthState.banned
            : cachedUser.profileComplete
            ? AppAuthState.authenticated
            : AppAuthState.needsProfileSetup;
        return;
      }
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
    try {
      await _beforeExplicitLogout?.call();
    } catch (_) {
      // Logout must continue even if best-effort device cleanup fails.
    }
    try {
      await _mediaCacheService.clearAllCachedMedia();
    } catch (_) {
      // Credentials and database cleanup must continue if file deletion fails.
    }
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
        mediaCacheService: ref.watch(mediaCacheServiceProvider),
      )..initialize();
      return notifier;
    });
