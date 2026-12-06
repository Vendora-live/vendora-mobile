import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/api/app_exception.dart';
import 'package:vendora_mobile/core/api/endpoints.dart';
import 'package:vendora_mobile/core/auth/token_storage.dart';
import 'package:vendora_mobile/core/services/auth_service.dart';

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
      data: {'email': 'a@b.com', 'password': 'x'},
    );
    await expectLater(
      service.register(email: 'a@b.com', password: 'x'),
      throwsA(isA<AppException>()),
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
}
