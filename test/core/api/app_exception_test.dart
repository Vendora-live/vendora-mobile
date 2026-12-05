import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/core/api/app_exception.dart';

DioException _status(int code, [Object? data]) {
  final req = RequestOptions(path: '/x');
  return DioException(
    requestOptions: req,
    type: DioExceptionType.badResponse,
    response: Response(requestOptions: req, statusCode: code, data: data),
  );
}

DioException _type(DioExceptionType t) => DioException(
  requestOptions: RequestOptions(path: '/x'),
  type: t,
);

void main() {
  group('AppException.from', () {
    final cases = <String, (Object, Type, String)>{
      'connectionError': (
        _type(DioExceptionType.connectionError),
        NetworkException,
        'errors.network',
      ),
      'connectionTimeout': (
        _type(DioExceptionType.connectionTimeout),
        RequestTimeoutException,
        'errors.timeout',
      ),
      'sendTimeout': (
        _type(DioExceptionType.sendTimeout),
        RequestTimeoutException,
        'errors.timeout',
      ),
      'receiveTimeout': (
        _type(DioExceptionType.receiveTimeout),
        RequestTimeoutException,
        'errors.timeout',
      ),
      '400': (_status(400), ValidationException, 'errors.validation'),
      '401': (_status(401), UnauthorizedException, 'errors.unauthorized'),
      '403': (_status(403), ForbiddenException, 'errors.forbidden'),
      '404': (_status(404), NotFoundException, 'errors.notFound'),
      '500': (_status(500), ServerException, 'errors.server'),
      '503': (_status(503), ServerException, 'errors.server'),
      'cancel': (
        _type(DioExceptionType.cancel),
        UnknownException,
        'errors.unknown',
      ),
      'plain Exception': (
        Exception('boom'),
        UnknownException,
        'errors.unknown',
      ),
      'StateError': (StateError('x'), UnknownException, 'errors.unknown'),
    };
    cases.forEach((name, c) {
      test(name, () {
        final e = AppException.from(c.$1);
        expect(e.runtimeType, c.$2);
        expect(e.messageKey, c.$3);
      });
    });

    test('returns an existing AppException unchanged', () {
      const e = NotFoundException();
      expect(identical(AppException.from(e), e), isTrue);
    });
  });

  group('400 backend message', () {
    ValidationException map(Object? data) =>
        AppException.from(_status(400, data)) as ValidationException;

    test('reads exception.message string (ApiError shape)', () {
      final e = map({
        'status': 400,
        'exception': {'message': 'Out of stock'},
      });
      expect(e.message, 'Out of stock');
    });
    test('reads top-level message', () {
      expect(map({'message': 'Bad'}).message, 'Bad');
    });
    test('reads top-level errorMessage', () {
      expect(map({'errorMessage': 'Bad2'}).message, 'Bad2');
    });
    test('joins field errors map from @Valid failures', () {
      final e = map({
        'exception': {
          'message': {
            'email': ['must not be blank', 'invalid'],
          },
        },
      });
      expect(e.message, 'must not be blank, invalid');
    });
    test('null when body has no message', () {
      expect(map({'status': 400}).message, isNull);
      expect(map('<html>').message, isNull);
      expect(map(null).message, isNull);
    });
  });
}
