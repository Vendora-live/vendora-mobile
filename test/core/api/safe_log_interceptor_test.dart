import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:vendora_mobile/core/api/safe_log_interceptor.dart';

void main() {
  late Dio dio;
  late List<String> logs;

  setUp(() {
    logs = [];
    dio = Dio(BaseOptions(baseUrl: 'http://test.local'));
    final adapter = DioAdapter(dio: dio);
    dio.httpClientAdapter = adapter;
    adapter.onPost(
      '/api/auth/mobile/login',
      (s) => s.reply(200, {
        'payload': {
          'accessToken': 'SECRET-ACCESS',
          'refreshToken': 'SECRET-REFRESH',
        },
      }),
      data: Matchers.any,
    );
    adapter.onPost(
      '/api/products',
      (s) => s.reply(200, {'name': 'visible-body'}),
      data: Matchers.any,
    );
    dio.interceptors.add(SafeLogInterceptor(logPrint: (o) => logs.add('$o')));
  });

  test('never logs headers or bodies of /api/auth/* requests', () async {
    await dio.post(
      '/api/auth/mobile/login',
      data: {'email': 'a@b.c', 'password': 'hunter2'},
      options: Options(headers: {'Authorization': 'Bearer SECRET-HEADER'}),
    );

    final all = logs.join('\n');
    expect(all, isNot(contains('hunter2')));
    expect(all, isNot(contains('SECRET-ACCESS')));
    expect(all, isNot(contains('SECRET-REFRESH')));
    expect(all, isNot(contains('SECRET-HEADER')));
    expect(all, contains('/api/auth/mobile/login'));
  });

  test('logs bodies of non-auth requests but never request headers', () async {
    await dio.post(
      '/api/products',
      data: {'q': 1},
      options: Options(headers: {'Authorization': 'Bearer SECRET-HEADER'}),
    );

    final all = logs.join('\n');
    expect(all, contains('visible-body'));
    expect(all, isNot(contains('SECRET-HEADER')));
  });
}
