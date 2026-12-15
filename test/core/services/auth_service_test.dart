import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/api/app_exception.dart';
import 'package:vendora_mobile/core/api/endpoints.dart';
import 'package:vendora_mobile/core/auth/token_storage.dart';
import 'package:vendora_mobile/core/services/auth_service.dart';

import '../../support/fake_token_storage.dart';

class _MockStorage extends Mock implements TokenStorage {}

const _creds = {'email': 'a@b.com', 'password': 'wrong'};

void main() {
  late Dio dio;
  late DioAdapter adapter;
  late AuthService service;

  setUp(() {
    dio = Dio(BaseOptions(baseUrl: 'http://test.local'));
    adapter = DioAdapter(dio: dio);
    dio.httpClientAdapter = adapter;
    service = AuthService(dio, _MockStorage());
  });

  test('login with bad credentials keeps the typed HTTP error', () async {
    adapter.onPost(
      Endpoints.mobileLogin,
      (s) => s.reply(401, {'status': 401}),
      data: _creds,
    );
    final call = service.login('a@b.com', 'wrong');
    await expectLater(
      call,
      throwsA(
        predicate<Object>((e) => AppException.from(e) is UnauthorizedException),
      ),
    );
  });

  test('login 400 keeps the backend message', () async {
    adapter.onPost(
      Endpoints.mobileLogin,
      (s) => s.reply(400, {
        'status': 400,
        'exception': {'message': 'Invalid email or password'},
      }),
      data: _creds,
    );
    await expectLater(
      service.login('a@b.com', 'wrong'),
      throwsA(
        predicate<Object>((e) {
          final ex = AppException.from(e);
          return ex is ValidationException &&
              ex.message == 'Invalid email or password';
        }),
      ),
    );
  });

  test('login without payload throws an AppException, not a String', () async {
    adapter.onPost(
      Endpoints.mobileLogin,
      (s) => s.reply(200, {'status': 200, 'payload': null}),
      data: _creds,
    );
    await expectLater(
      service.login('a@b.com', 'wrong'),
      throwsA(isA<AppException>()),
    );
  });

  test('register failure body throws an AppException, not a String', () async {
    adapter.onPost(
      Endpoints.register,
      (s) => s.reply(200, {'status': 500}),
      data: {
        'email': 'a@b.com',
        'firstName': 'Ada',
        'lastName': 'Lovelace',
        'password': 'x',
      },
    );
    await expectLater(
      service.register(
        email: 'a@b.com',
        firstName: 'Ada',
        lastName: 'Lovelace',
        password: 'x',
      ),
      throwsA(isA<AppException>()),
    );
  });

  test('register POSTs firstName and lastName after email', () async {
    adapter.onPost(
      Endpoints.register,
      (s) => s.reply(200, {'status': 200}),
      data: {
        'email': 'a@b.com',
        'firstName': 'Ada',
        'lastName': 'Lovelace',
        'password': 'secret1',
      },
    );
    await service.register(
      email: 'a@b.com',
      firstName: 'Ada',
      lastName: 'Lovelace',
      password: 'secret1',
    );
  });

  test('verifyTotp without payload throws an AppException', () async {
    adapter.onPost(
      Endpoints.mobileVerifyTotp,
      (s) => s.reply(200, {'status': 200, 'payload': null}),
      data: {'pendingToken': 'p', 'code': '123456'},
    );
    await expectLater(
      service.verifyTotp('p', '123456'),
      throwsA(isA<AppException>()),
    );
  });

  test('verifyEmail GETs the token as a query parameter', () async {
    adapter.onGet(
      Endpoints.verifyEmail,
      (s) => s.reply(200, {'status': 200, 'payload': 'ok'}),
      queryParameters: {'token': 'abc'},
    );
    await service.verifyEmail('abc');
  });

  test('verifyEmail invalid token keeps the backend errorKey', () async {
    adapter.onGet(
      Endpoints.verifyEmail,
      (s) => s.reply(400, {
        'status': 400,
        'exception': {
          'message': 'Token has expired!',
          'errorKey': 'TOKEN_HAS_EXPIRED',
        },
      }),
      queryParameters: {'token': 'old'},
    );
    await expectLater(
      service.verifyEmail('old'),
      throwsA(
        predicate<Object>((e) {
          final ex = AppException.from(e);
          return ex is ValidationException &&
              ex.errorKey == 'TOKEN_HAS_EXPIRED';
        }),
      ),
    );
  });

  test('resendVerification POSTs the email', () async {
    adapter.onPost(
      Endpoints.resendVerification,
      (s) => s.reply(200, {'status': 200, 'payload': 'sent'}),
      data: {'email': 'a@b.com'},
    );
    await service.resendVerification('a@b.com');
  });

  test('resetPassword POSTs token and newPassword', () async {
    adapter.onPost(
      Endpoints.resetPassword,
      (s) => s.reply(200, {'status': 200, 'payload': 'done'}),
      data: {'token': 't1', 'newPassword': 'secret1'},
    );
    await service.resetPassword('t1', 'secret1');
  });

  group('Google + web handoff', () {
    test('loginWithGoogle POSTs {idToken} and stores the session', () async {
      final storage = FakeTokenStorage();
      service = AuthService(dio, storage);
      adapter.onPost(
        Endpoints.mobileGoogle,
        (s) => s.reply(200, {
          'status': 200,
          'payload': {
            'accessToken': 'a',
            'refreshToken': 'r',
            'email': 'g@b.com',
            'role': 'INDIVIDUAL',
          },
        }),
        data: {'idToken': 'g-token'},
      );
      final auth = await service.loginWithGoogle('g-token');
      expect(auth.accessToken, 'a');
      expect(storage.access, 'a');
      expect(auth.requiresTwoFactor, isFalse);
    });

    test(
      'loginWithGoogle with 2FA returns the pending token, no session',
      () async {
        final storage = _MockStorage();
        service = AuthService(dio, storage);
        adapter.onPost(
          Endpoints.mobileGoogle,
          (s) => s.reply(200, {
            'status': 200,
            'payload': {
              'requiresTwoFactor': true,
              'twoFactorPendingToken': 'pend',
            },
          }),
          data: {'idToken': 'g-token'},
        );
        final auth = await service.loginWithGoogle('g-token');
        expect(auth.requiresTwoFactor, isTrue);
        expect(auth.twoFactorPendingToken, 'pend');
        verifyNever(() => storage.saveSession(any()));
      },
    );

    test('loginWithGoogle 400 keeps the errorKey', () async {
      adapter.onPost(
        Endpoints.mobileGoogle,
        (s) => s.reply(400, {
          'status': 400,
          'exception': {'message': 'bad', 'errorKey': 'GOOGLE_TOKEN_INVALID'},
        }),
        data: {'idToken': 'x'},
      );
      await expectLater(
        service.loginWithGoogle('x'),
        throwsA(
          predicate<Object>((e) {
            final ex = AppException.from(e);
            return ex is ValidationException &&
                ex.errorKey == 'GOOGLE_TOKEN_INVALID';
          }),
        ),
      );
    });

    test('createWebHandoff POSTs and returns the code', () async {
      adapter.onPost(
        Endpoints.mobileWebHandoff,
        (s) => s.reply(200, {
          'status': 200,
          'payload': {'code': 'abc_DEF-123'},
        }),
      );
      expect(await service.createWebHandoff(), 'abc_DEF-123');
    });

    test('createWebHandoff without a code throws an AppException', () async {
      adapter.onPost(
        Endpoints.mobileWebHandoff,
        (s) => s.reply(200, {'status': 200, 'payload': null}),
      );
      await expectLater(
        service.createWebHandoff(),
        throwsA(isA<AppException>()),
      );
    });
  });
}
