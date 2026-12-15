import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/features/auth/auth_widgets.dart';

DioException _bad(int status, String key) {
  final req = RequestOptions(path: '/x');
  return DioException(
    requestOptions: req,
    type: DioExceptionType.badResponse,
    response: Response(
      requestOptions: req,
      statusCode: status,
      data: {
        'exception': {'message': 'English text', 'errorKey': key},
      },
    ),
  );
}

void main() {
  test('a translated errorKey wins over the English backend message', () {
    expect(
      authErrorMessage(
        _bad(400, 'TWO_FACTOR_INVALID_CODE'),
        exists: (_) => true,
        translate: (k) => 'tr:$k',
      ),
      'tr:errors.backend.TWO_FACTOR_INVALID_CODE',
    );
  });

  test('an untranslated errorKey still shows the backend message', () {
    expect(
      authErrorMessage(
        _bad(400, 'SOMETHING_NEW'),
        exists: (_) => false,
        translate: (k) => k,
      ),
      'English text',
    );
  });

  test('field validation keeps the specific backend text', () {
    expect(
      authErrorMessage(
        _bad(400, 'VALIDATION_ERROR'),
        exists: (_) => true,
        translate: (k) => k,
      ),
      'English text',
    );
  });

  // Errors a user can meet on the sign-in, 2FA and register screens.
  for (final lang in ['en', 'tr']) {
    test('$lang.json translates the sign-in errors', () {
      final json =
          jsonDecode(File('assets/i18n/$lang.json').readAsStringSync())
              as Map<String, dynamic>;
      final errors = json['errors'] as Map<String, dynamic>;
      expect(errors['tooManyAttempts'], isNotNull);
      expect(
        (errors['backend'] as Map<String, dynamic>).keys,
        containsAll([
          'INVALID_EMAIL_OR_PASSWORD',
          'EMAIL_ALREADY_EXISTS',
          'TWO_FACTOR_INVALID_CODE',
          'TWO_FACTOR_PENDING_TOKEN_INVALID',
          'TWO_FACTOR_NOT_SETUP',
        ]),
      );
    });
  }
}
