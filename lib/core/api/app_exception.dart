import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';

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
          400 => ValidationException(
            _backendMessage(res?.data),
            _backendErrorKey(res?.data),
          ),
          401 => const UnauthorizedException(),
          403 => const ForbiddenException(),
          404 => const NotFoundException(),
          429 => const TooManyAttemptsException(),
          final c? when c >= 500 => ServerException(
            _backendErrorKey(res?.data),
          ),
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

/// Backend error body `exception.errorKey` = the `MessageType` enum name (BE-3).
String? _backendErrorKey(Object? data) {
  if (data is! Map || data['exception'] is! Map) return null;
  final key = (data['exception'] as Map)['errorKey'];
  return key is String && key.isNotEmpty ? key : null;
}

/// User-facing text for [error]. A validation error with an `errorKey` shows
/// `errors.backend.<KEY>` when that key is translated, otherwise the backend
/// message; a server error does the same without the message; every other error shows its translated [AppException.messageKey].
/// [exists] / [translate] default to easy_localization.
String appExceptionText(
  Object error, {
  bool Function(String key)? exists,
  String Function(String key)? translate,
}) {
  final e = AppException.from(error);
  final tr = translate ?? (k) => k.tr();
  // easy_localization returns the key itself when it has no translation.
  final has = exists ?? (k) => tr(k) != k;
  if (e is ValidationException) {
    final key = e.backendKey;
    if (key != null && has(key)) return tr(key);
    if (e.message != null) return e.message!;
  }
  if (e is ServerException && e.errorKey != null) {
    final key = 'errors.backend.${e.errorKey}';
    if (has(key)) return tr(key);
  }
  return tr(e.messageKey);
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

/// Rate limit or lockout: waiting is the only fix.
class TooManyAttemptsException extends AppException {
  const TooManyAttemptsException();
  @override
  String get messageKey => 'errors.tooManyAttempts';
}

class ValidationException extends AppException {
  const ValidationException([this.message, this.errorKey]);
  final String? message;

  /// Backend `MessageType` name, when the backend sends it.
  final String? errorKey;

  String? get backendKey =>
      errorKey == null ? null : 'errors.backend.$errorKey';
  @override
  String get messageKey => 'errors.validation';
}

class ServerException extends AppException {
  const ServerException([this.errorKey]);

  /// Set when the backend knows what is down (e.g. the payment provider).
  final String? errorKey;

  @override
  String get messageKey => 'errors.server';
}

class UnknownException extends AppException {
  const UnknownException();
  @override
  String get messageKey => 'errors.unknown';
}
