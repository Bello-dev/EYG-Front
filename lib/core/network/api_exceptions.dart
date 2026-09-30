/// API Exception Classes
///
/// Custom exceptions for handling API errors from Django backend.
class ApiException implements Exception {
  const ApiException({required this.message, this.statusCode, this.data});
  final String message;
  final int? statusCode;
  final dynamic data;

  @override
  String toString() => 'ApiException: $message (status: $statusCode)';
}

/// Network error (no internet connection)
class NetworkException extends ApiException {
  const NetworkException({
    super.message =
        'We could not connect. Please check your internet connection and try again.',
    super.statusCode,
  });
}

/// Server error (500, 502, 503, etc.)
class ServerException extends ApiException {
  const ServerException({
    super.message = 'Something went wrong. Please try again in a moment.',
    super.statusCode,
  });
}

/// Authentication error (401)
class UnauthorizedException extends ApiException {
  const UnauthorizedException({
    super.message = 'Session expired. Please log in again.',
    super.statusCode = 401,
  });
}

/// Forbidden error (403)
class ForbiddenException extends ApiException {
  const ForbiddenException({
    super.message = 'You don\'t have permission to perform this action.',
    super.statusCode = 403,
  });
}

/// Banned/Suspended account (403 with suspended message)
class BannedException extends ForbiddenException {
  const BannedException({super.message = 'Your account has been suspended.'});
}

/// Not found error (404)
class NotFoundException extends ApiException {
  const NotFoundException({
    super.message = 'The requested resource was not found.',
    super.statusCode = 404,
  });
}

/// Validation error (400) - typically from Django serializer
class ValidationException extends ApiException {
  const ValidationException({
    super.message = 'Validation error. Please check your input.',
    super.statusCode = 400,
    this.fieldErrors,
    super.data,
  });
  final Map<String, List<String>>? fieldErrors;

  /// Get error message for a specific field
  String? getFieldError(String field) => fieldErrors?[field]?.first;

  /// Get all field errors as a single string
  String get allErrors {
    if (fieldErrors == null || fieldErrors!.isEmpty) return message;
    return fieldErrors!.entries
        .map((e) => '${e.key}: ${e.value.join(", ")}')
        .join('\n');
  }
}

/// Timeout error
class TimeoutException extends ApiException {
  const TimeoutException({
    super.message = 'This is taking too long. Please try again.',
  });
}

/// Rate limit error (429)
class RateLimitException extends ApiException {
  const RateLimitException({
    super.message = 'Too many requests. Please wait and try again.',
    super.statusCode = 429,
    this.retryAfterSeconds,
  });
  final int? retryAfterSeconds;
}
