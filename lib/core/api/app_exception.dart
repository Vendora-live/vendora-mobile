import 'package:dio/dio.dart';

/// Typed app-level error. Map any thrown object with [AppException.from];
/// show [messageKey] (i18n) in the UI, never `toString()`.
sealed class AppException implements Exception {
  const AppException();

  String get messageKey;

  factory AppException.from(Object error) {
    if (error is AppException) return error;
    if (error is! DioException) return const UnknownException();
    switch (error.type) {
      case DioExceptionType.connectionError:
        return const NetworkException();
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const RequestTimeoutException();
      case DioExceptionType.badResponse:
        final res = error.response;
        return switch (res?.statusCode) {
          400 => ValidationException(_backendMessage(res?.data)),
          401 => const UnauthorizedException(),
          403 => const ForbiddenException(),
          404 => const NotFoundException(),
          final c? when c >= 500 => const ServerException(),
          _ => const UnknownException(),
        };
      default:
        return const UnknownException();
    }
  }
}

/// Backend 400 body: `{status, exception: {message: String | {field: [msgs]}}}`.
String? _backendMessage(Object? data) {
  if (data is! Map) return null;
  final raw =
      (data['exception'] is Map
          ? (data['exception'] as Map)['message']
          : null) ??
      data['message'] ??
      data['errorMessage'];
  if (raw is String) return raw.isEmpty ? null : raw;
  if (raw is Map) {
    final parts = raw.values
        .expand((v) => v is Iterable ? v : [v])
        .map((v) => v.toString())
        .where((s) => s.isNotEmpty)
        .toList();
    return parts.isEmpty ? null : parts.join(', ');
  }
  return null;
}

class NetworkException extends AppException {
  const NetworkException();
  @override
  String get messageKey => 'errors.network';
}

class RequestTimeoutException extends AppException {
  const RequestTimeoutException();
  @override
  String get messageKey => 'errors.timeout';
}

class UnauthorizedException extends AppException {
  const UnauthorizedException();
  @override
  String get messageKey => 'errors.unauthorized';
}

class ForbiddenException extends AppException {
  const ForbiddenException();
  @override
  String get messageKey => 'errors.forbidden';
}

class NotFoundException extends AppException {
  const NotFoundException();
  @override
  String get messageKey => 'errors.notFound';
}

class ValidationException extends AppException {
  const ValidationException([this.message]);
  final String? message;
  @override
  String get messageKey => 'errors.validation';
}

class ServerException extends AppException {
  const ServerException();
  @override
  String get messageKey => 'errors.server';
}

class UnknownException extends AppException {
  const UnknownException();
  @override
  String get messageKey => 'errors.unknown';
}
