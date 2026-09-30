import 'dart:async';

import 'package:dio/dio.dart';

import '../../services/storage_service.dart';
import '../auth/admin_step_up_token_store.dart';
import '../auth/auth_session_manager.dart';
import '../logging/app_logger.dart';
import 'api_endpoints.dart';
import 'api_exceptions.dart';

/// Auth Interceptor
///
/// Automatically attaches JWT tokens to requests and handles token refresh.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({required StorageService storageService, required Dio dio})
    : _storageService = storageService,
      _dio = dio;
  final StorageService _storageService;
  final Dio _dio;
  Completer<bool>? _refreshCompleter;

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.extra['skipAuth'] == true) {
      return handler.next(options);
    }

    // Skip auth for public endpoints
    final publicEndpoints = [
      ApiEndpoints.sendOtp,
      ApiEndpoints.verifyOtp,
      ApiEndpoints.refreshToken,
      ApiEndpoints.health,
      ApiEndpoints.versionCheck,
    ];

    if (publicEndpoints.any((e) => options.path.contains(e))) {
      return handler.next(options);
    }

    // Attach access token
    final accessToken = await _storageService.getAccessToken();
    if (accessToken != null && accessToken.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $accessToken';
    }

    // Attach the process-local elevation proof only to admin API calls.
    // It is never persisted and expires independently on the server.
    if (options.path.contains('/admin/')) {
      final stepUp = AdminStepUpTokenStore.instance.validToken;
      if (stepUp != null) {
        options.headers['X-Admin-Step-Up'] = stepUp;
      }
    }

    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final isUnauthorized = err.response?.statusCode == 401;
    final isRefreshRequest = err.requestOptions.path.contains(
      ApiEndpoints.refreshToken,
    );
    final isAuthSkipped = err.requestOptions.extra['skipAuth'] == true;
    final hasRetried = err.requestOptions.extra['hasRetried'] == true;

    // Handle 401 - try to refresh token
    if (isUnauthorized && !isRefreshRequest && !isAuthSkipped && !hasRetried) {
      try {
        final refreshed = await _refreshTokenOnce();
        if (refreshed) {
          // Retry the original request
          final retryResponse = await _retryRequest(err.requestOptions);
          return handler.resolve(retryResponse);
        }

        // Only an explicit rejected refresh logs the user out. Transient
        // network errors keep the persisted tokens so reminders stay tied
        // to this device.

        await _storageService.deleteTokens();
        AdminStepUpTokenStore.instance.clear();
        AuthSessionManager.instance.notifySessionExpired();
      } catch (e) {
        if (!_isTransientRefreshError(e)) {
          await _storageService.deleteTokens();
          AdminStepUpTokenStore.instance.clear();
          AuthSessionManager.instance.notifySessionExpired();
        }
      }
    }

    handler.next(err);
  }

  Future<bool> _refreshTokenOnce() async {
    if (_refreshCompleter != null) {
      return _refreshCompleter!.future;
    }

    final completer = Completer<bool>();
    _refreshCompleter = completer;

    try {
      final refreshed = await _refreshToken();
      completer.complete(refreshed);
      return refreshed;
    } catch (e) {
      completer.complete(false);
      rethrow;
    } finally {
      _refreshCompleter = null;
    }
  }

  /// Refresh the access token using refresh token
  Future<bool> _refreshToken() async {
    final refreshToken = await _storageService.getRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      return false;
    }

    try {
      final response = await _dio.post(
        ApiEndpoints.refreshToken,
        data: {'refresh': refreshToken},
        options: Options(
          // Don't use interceptors for this request
          extra: {'skipAuth': true},
        ),
      );

      if (response.statusCode == 200) {
        final newAccessToken = response.data['access'] as String;
        await _storageService.saveAccessToken(newAccessToken);

        // If new refresh token is provided, save it too
        if (response.data['refresh'] != null) {
          await _storageService.saveRefreshToken(
            response.data['refresh'] as String,
          );
        }

        return true;
      }
    } on DioException catch (e) {
      final apiError = e.error;
      final status = e.response?.statusCode ?? 0;
      if (apiError is NetworkException ||
          apiError is TimeoutException ||
          status >= 500 ||
          e.response == null) {
        rethrow;
      }
      // Token refresh was rejected by the backend.
    }

    return false;
  }

  bool _isTransientRefreshError(Object error) {
    if (error is DioException) {
      final apiError = error.error;
      return apiError is NetworkException ||
          apiError is TimeoutException ||
          (error.response?.statusCode ?? 0) >= 500 ||
          error.response == null;
    }
    return false;
  }

  /// Retry the original request with new token
  Future<Response<dynamic>> _retryRequest(RequestOptions requestOptions) async {
    final accessToken = await _storageService.getAccessToken();
    final retryExtra = Map<String, dynamic>.from(requestOptions.extra);
    retryExtra['hasRetried'] = true;

    final options = Options(
      method: requestOptions.method,
      headers: {
        ...requestOptions.headers,
        'Authorization': 'Bearer $accessToken',
      },
      extra: retryExtra,
    );

    return _dio.request<dynamic>(
      requestOptions.path,
      data: requestOptions.data,
      queryParameters: requestOptions.queryParameters,
      options: options,
    );
  }
}

/// Error Handler Interceptor
///
/// Converts Dio errors to custom ApiExceptions.
class ErrorHandlerInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final exception = _mapException(err);
    handler.reject(
      DioException(
        requestOptions: err.requestOptions,
        response: err.response,
        type: err.type,
        error: exception,
      ),
    );
  }

  ApiException _mapException(DioException err) {
    switch (err.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const TimeoutException();

      case DioExceptionType.connectionError:
        return const NetworkException();

      case DioExceptionType.badResponse:
        return _mapResponseError(err.response);

      case DioExceptionType.cancel:
        return const ApiException(message: 'Request cancelled');

      default:
        return ApiException(
          message: err.message ?? 'An unexpected error occurred',
        );
    }
  }

  ApiException _mapResponseError(Response<dynamic>? response) {
    if (response == null) {
      return const ApiException(message: 'No response from server');
    }

    final statusCode = response.statusCode;
    final data = response.data;

    switch (statusCode) {
      case 400:
        // Parse Django REST Framework validation errors
        if (data is Map<String, dynamic>) {
          final fieldErrors = <String, List<String>>{};
          data.forEach((key, value) {
            if (value is List) {
              fieldErrors[key] = value.map((e) => e.toString()).toList();
            } else if (value is String) {
              fieldErrors[key] = [value];
            }
          });

          // Check for non-field errors
          final nonFieldErrors =
              fieldErrors['non_field_errors'] ?? fieldErrors['detail'] ?? [];
          final firstFieldError = fieldErrors.values
              .expand((messages) => messages)
              .firstOrNull;

          return ValidationException(
            message: nonFieldErrors.isNotEmpty
                ? nonFieldErrors.first
                : firstFieldError ?? 'Validation error',
            fieldErrors: fieldErrors,
            data: data,
            statusCode: statusCode,
          );
        }
        return const ValidationException();

      case 401:
        return const UnauthorizedException();

      case 403:
        final message = data is Map ? data['detail'] as String? : null;
        // Detect banned/suspended account
        if (message != null &&
            (message.contains('suspendu') ||
                message.contains('banned') ||
                message.contains('suspended'))) {
          return BannedException(message: message);
        }
        return ForbiddenException(
          message:
              message ?? 'You don\'t have permission to perform this action.',
        );

      case 404:
        final message = data is Map ? data['detail'] : null;
        return NotFoundException(
          message: message ?? 'The requested resource was not found.',
        );

      case 429:
        final retryAfter = response.headers.value('Retry-After');
        return RateLimitException(
          retryAfterSeconds: retryAfter != null
              ? int.tryParse(retryAfter)
              : null,
        );

      case 500:
      case 502:
      case 503:
      case 504:
        return ServerException(statusCode: statusCode);

      default:
        final message = data is Map ? data['detail'] ?? data['message'] : null;
        return ApiException(
          message: message ?? 'An error occurred',
          statusCode: statusCode,
          data: data,
        );
    }
  }
}

/// Logging Interceptor (for development)
class LoggingInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    AppLogger.network(options.method, options.uri.toString());
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    AppLogger.network(
      response.requestOptions.method,
      response.requestOptions.uri.toString(),
      statusCode: response.statusCode,
    );
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    AppLogger.w(
      'Network error ${err.response?.statusCode ?? '-'} ${err.requestOptions.uri}',
      err.message,
    );
    handler.next(err);
  }
}
