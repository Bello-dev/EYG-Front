import 'package:dio/dio.dart';

import '../../services/storage_service.dart';
import 'api_endpoints.dart';
import 'api_exceptions.dart';

/// Auth Interceptor
///
/// Automatically attaches JWT tokens to requests and handles token refresh.
class AuthInterceptor extends Interceptor {
  final StorageService _storageService;
  final Dio _dio;

  AuthInterceptor({
    required StorageService storageService,
    required Dio dio,
  })  : _storageService = storageService,
        _dio = dio;

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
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

    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    // Handle 401 - try to refresh token
    if (err.response?.statusCode == 401) {
      try {
        final refreshed = await _refreshToken();
        if (refreshed) {
          // Retry the original request
          final retryResponse = await _retryRequest(err.requestOptions);
          return handler.resolve(retryResponse);
        }
      } catch (e) {
        // Refresh failed - clear tokens and propagate error
        await _storageService.deleteTokens();
      }
    }

    handler.next(err);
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
    } catch (e) {
      // Token refresh failed
    }

    return false;
  }

  /// Retry the original request with new token
  Future<Response<dynamic>> _retryRequest(RequestOptions requestOptions) async {
    final accessToken = await _storageService.getAccessToken();
    final options = Options(
      method: requestOptions.method,
      headers: {
        ...requestOptions.headers,
        'Authorization': 'Bearer $accessToken',
      },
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
          final nonFieldErrors = fieldErrors['non_field_errors'] ??
              fieldErrors['detail'] ??
              [];

          return ValidationException(
            message: nonFieldErrors.isNotEmpty
                ? nonFieldErrors.first
                : 'Validation error',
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
          message: message ?? 'You don\'t have permission to perform this action.',
        );

      case 404:
        final message = data is Map ? data['detail'] : null;
        return NotFoundException(
          message: message ?? 'The requested resource was not found.',
        );

      case 429:
        final retryAfter = response.headers.value('Retry-After');
        return RateLimitException(
          retryAfterSeconds: retryAfter != null ? int.tryParse(retryAfter) : null,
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
    print('→ ${options.method} ${options.uri}');
    if (options.data != null) {
      print('   Body: ${options.data}');
    }
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    print('← ${response.statusCode} ${response.requestOptions.uri}');
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    print('✕ ${err.response?.statusCode} ${err.requestOptions.uri}');
    print('   Error: ${err.message}');
    handler.next(err);
  }
}
