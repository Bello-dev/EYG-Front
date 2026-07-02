import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';

import '../../services/storage_service.dart';
import 'api_endpoints.dart';
import 'api_interceptors.dart';
import 'tls_pinning_stub.dart'
    if (dart.library.io) 'tls_pinning_io.dart';

/// API Client
///
/// Dio HTTP client configured for Django REST Framework backend.
class ApiClient {
  ApiClient({
    required StorageService storageService,
    String? baseUrl,
    bool enableLogging = false,
  }) : _storageService = storageService {
    _dio = Dio(
      BaseOptions(
        baseUrl: baseUrl ?? ApiEndpoints.baseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        sendTimeout: const Duration(seconds: 30),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Accept-Language':
              WidgetsBinding.instance.platformDispatcher.locale.languageCode,
        },
      ),
    );

    configureTlsPinningForDio(_dio.httpClientAdapter);

    // Add interceptors
    _dio.interceptors.addAll([
      AuthInterceptor(storageService: _storageService, dio: _dio),
      ErrorHandlerInterceptor(),
      if (enableLogging) LoggingInterceptor(),
    ]);
  }
  late final Dio _dio;
  final StorageService _storageService;

  /// Get the Dio instance for direct access if needed
  Dio get dio => _dio;

  // ============================================
  // HTTP METHODS
  // ============================================

  /// GET request
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async => _dio.get<T>(
    path,
    queryParameters: queryParameters,
    options: options,
    cancelToken: cancelToken,
  );

  /// POST request
  Future<Response<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async => _dio.post<T>(
    path,
    data: data,
    queryParameters: queryParameters,
    options: options,
    cancelToken: cancelToken,
  );

  /// PUT request
  Future<Response<T>> put<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async => _dio.put<T>(
    path,
    data: data,
    queryParameters: queryParameters,
    options: options,
    cancelToken: cancelToken,
  );

  /// PATCH request
  Future<Response<T>> patch<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async => _dio.patch<T>(
    path,
    data: data,
    queryParameters: queryParameters,
    options: options,
    cancelToken: cancelToken,
  );

  /// DELETE request
  Future<Response<T>> delete<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async => _dio.delete<T>(
    path,
    data: data,
    queryParameters: queryParameters,
    options: options,
    cancelToken: cancelToken,
  );

  // ============================================
  // MULTIPART (File Upload)
  // ============================================

  /// Upload file
  Future<Response<T>> uploadFile<T>(
    String path, {
    required String filePath,
    required String fieldName,
    Map<String, dynamic>? additionalFields,
    Options? options,
    void Function(int, int)? onSendProgress,
    CancelToken? cancelToken,
  }) async {
    final formData = FormData.fromMap({
      fieldName: await MultipartFile.fromFile(filePath),
      ...?additionalFields,
    });

    return _dio.post<T>(
      path,
      data: formData,
      options: options,
      onSendProgress: onSendProgress,
      cancelToken: cancelToken,
    );
  }
}
