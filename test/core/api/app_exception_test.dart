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
      '429': (_status(429), TooManyAttemptsException, 'errors.tooManyAttempts'),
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

  group('400 backend errorKey (BE-3)', () {
    ValidationException map(Object? data) =>
        AppException.from(_status(400, data)) as ValidationException;

    test('reads exception.errorKey', () {
      final e = map({
        'exception': {
          'message': 'This coupon has expired.',
          'errorKey': 'COUPON_EXPIRED',
        },
      });
      expect(e.errorKey, 'COUPON_EXPIRED');
      expect(e.message, 'This coupon has expired.');
      expect(e.backendKey, 'errors.backend.COUPON_EXPIRED');
    });
    test('null when the backend sends no errorKey (today)', () {
      final e = map({
        'exception': {'message': 'x'},
      });
      expect(e.errorKey, isNull);
      expect(e.backendKey, isNull);
    });
    test('blank or non-string errorKey is ignored', () {
      expect(
        map({
          'exception': {'message': 'x', 'errorKey': ''},
        }).errorKey,
        isNull,
      );
      expect(
        map({
          'exception': {'message': 'x', 'errorKey': 5},
        }).errorKey,
        isNull,
      );
    });
  });

  group('appExceptionText', () {
    final expired = AppException.from(
      _status(400, {
        'exception': {'message': 'Expired!', 'errorKey': 'COUPON_EXPIRED'},
      }),
    );

    test('uses the translated errors.backend.<KEY> when it exists', () {
      final text = appExceptionText(
        expired,
        exists: (k) => k == 'errors.backend.COUPON_EXPIRED',
        translate: (k) => 'tr:$k',
      );
      expect(text, 'tr:errors.backend.COUPON_EXPIRED');
    });
    test(
      'falls back to the backend message when the key is not translated',
      () {
        final text = appExceptionText(
          expired,
          exists: (_) => false,
          translate: (k) => 'tr:$k',
        );
        expect(text, 'Expired!');
      },
    );
    test('falls back to the backend message when there is no errorKey', () {
      final e = AppException.from(
        _status(400, {
          'exception': {'message': 'Plain'},
        }),
      );
      expect(
        appExceptionText(e, exists: (_) => true, translate: (k) => 'tr:$k'),
        'Plain',
      );
    });
    test('a 5xx with a translated errorKey says what is down', () {
      final e = _status(503, {
        'exception': {
          'message': 'x',
          'errorKey': 'PAYMENT_PROVIDER_UNAVAILABLE',
        },
      });
      String text({required bool known}) =>
          appExceptionText(e, exists: (_) => known, translate: (k) => 'tr:$k');
      expect(
        text(known: true),
        'tr:errors.backend.PAYMENT_PROVIDER_UNAVAILABLE',
      );
      expect(text(known: false), 'tr:errors.server');
    });
    test('non-validation errors use their messageKey', () {
      expect(
        appExceptionText(
          const NetworkException(),
          exists: (_) => false,
          translate: (k) => 'tr:$k',
        ),
        'tr:errors.network',
      );
    });
  });
}
