import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:vendora_mobile/core/api/auth_interceptor.dart';
import 'package:vendora_mobile/core/auth/token_storage.dart';

import '../../support/fake_token_storage.dart';

const _refreshPath = '/api/auth/mobile/refresh';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeTokenStorage storage;
  late Dio dio;
  late DioAdapter adapter;
  late Dio refreshDio;
  late DioAdapter refreshAdapter;
  late int refreshCalls;
  late int expiredCalls;

  void stubRefreshOk({Duration? delay}) {
    refreshAdapter.onPost(_refreshPath, (server) {
      refreshCalls++;
      server.reply(200, {
        'payload': {'accessToken': 'new', 'refreshToken': 'r2'},
      }, delay: delay ?? Duration.zero);
    }, data: {'refreshToken': 'r1'});
  }

  setUp(() {
    refreshCalls = 0;
    expiredCalls = 0;
    storage = FakeTokenStorage();
    dio = Dio(BaseOptions(baseUrl: 'http://test.local'));
    adapter = DioAdapter(dio: dio);
    dio.httpClientAdapter = adapter;
    refreshDio = Dio(BaseOptions(baseUrl: 'http://test.local'));
    refreshAdapter = DioAdapter(dio: refreshDio);
    refreshDio.httpClientAdapter = refreshAdapter;
    dio.interceptors.add(
      AuthInterceptor(
        dio: dio,
        refreshDio: refreshDio,
        storage: storage,
        onSessionExpired: () => expiredCalls++,
      ),
    );
  });

  void stubSecure() {
    adapter.onGet(
      '/api/secure',
      (s) => s.reply(401, {}),
      headers: {'Authorization': 'Bearer old'},
    );
    adapter.onGet(
      '/api/secure',
      (s) => s.reply(200, {'ok': true}),
      headers: {'Authorization': 'Bearer new'},
    );
  }

  test('adds Authorization: Bearer <token> when a token is stored', () async {
    storage.access = 'abc123';
    adapter.onGet(
      '/api/ping',
      (s) => s.reply(200, {'ok': true}),
      headers: {'Authorization': 'Bearer abc123'},
    );

    final res = await dio.get('/api/ping');

    expect(res.statusCode, 200);
    expect(res.requestOptions.headers['Authorization'], 'Bearer abc123');
  });

  test('sends no Authorization header when no token exists', () async {
    adapter.onGet('/api/ping', (s) => s.reply(200, {'ok': true}));

    final res = await dio.get('/api/ping');

    expect(res.requestOptions.headers.containsKey('Authorization'), isFalse);
  });

  test(
    '401 with no refresh token passes the error through, no refresh call',
    () async {
      adapter.onGet('/api/secure', (s) => s.reply(401, {}));

      await expectLater(
        dio.get('/api/secure'),
        throwsA(
          isA<DioException>().having(
            (e) => e.response?.statusCode,
            'status',
            401,
          ),
        ),
      );
      expect(refreshCalls, 0);
    },
  );

  test('401 on an already-retried request clears stored tokens', () async {
    storage.access = 'old';
    storage.refresh = 'r1';
    adapter.onGet('/api/secure', (s) => s.reply(401, {}));

    await expectLater(
      dio.get('/api/secure', options: Options(extra: {'isRetry': true})),
      throwsA(isA<DioException>()),
    );

    expect(storage.access, isNull);
    expect(storage.refresh, isNull);
    expect(expiredCalls, 1);
  });

  test(
    '401 -> one refresh call -> original request retried with new token',
    () async {
      storage.access = 'old';
      storage.refresh = 'r1';
      stubSecure();
      stubRefreshOk();

      final res = await dio.get('/api/secure');

      expect(res.statusCode, 200);
      expect(res.requestOptions.headers['Authorization'], 'Bearer new');
      expect(refreshCalls, 1);
      expect(storage.access, 'new');
      expect(storage.refresh, 'r2');
      expect(expiredCalls, 0);
    },
  );

  test('3 concurrent 401s share exactly one refresh call', () async {
    storage.access = 'old';
    storage.refresh = 'r1';
    stubSecure();
    stubRefreshOk(delay: const Duration(milliseconds: 50));

    final results = await Future.wait([
      dio.get('/api/secure'),
      dio.get('/api/secure'),
      dio.get('/api/secure'),
    ]);

    expect(results.map((r) => r.statusCode), [200, 200, 200]);
    expect(refreshCalls, 1);
  });

  test(
    'refresh 401 -> tokens cleared and onSessionExpired called once',
    () async {
      storage.access = 'old';
      storage.refresh = 'r1';
      stubSecure();
      refreshAdapter.onPost(_refreshPath, (s) {
        refreshCalls++;
        s.reply(401, {}, delay: const Duration(milliseconds: 50));
      }, data: {'refreshToken': 'r1'});

      final results = await Future.wait([
        dio.get('/api/secure').then<Object>((_) => 'ok').catchError((e) => e),
        dio.get('/api/secure').then<Object>((_) => 'ok').catchError((e) => e),
      ]);

      expect(results.every((r) => r is DioException), isTrue);
      expect(refreshCalls, 1);
      expect(storage.access, isNull);
      expect(storage.refresh, isNull);
      expect(expiredCalls, 1);
    },
  );

  test('refresh network error keeps tokens and session', () async {
    storage.access = 'old';
    storage.refresh = 'r1';
    stubSecure();
    refreshAdapter.onPost(
      _refreshPath,
      (s) => s.throws(
        0,
        DioException(
          requestOptions: RequestOptions(path: _refreshPath),
          type: DioExceptionType.connectionError,
        ),
      ),
      data: {'refreshToken': 'r1'},
    );

    await expectLater(dio.get('/api/secure'), throwsA(isA<DioException>()));

    expect(storage.access, 'old');
    expect(storage.refresh, 'r1');
    expect(expiredCalls, 0);
  });

  test(
    'storage error during refresh does not hang; next 401 can refresh',
    () async {
      final flaky = _FlakyStorage(access: 'old', refresh: 'r1');
      final d = Dio(BaseOptions(baseUrl: 'http://test.local'));
      final a = DioAdapter(dio: d);
      d.httpClientAdapter = a;
      d.interceptors.add(
        AuthInterceptor(
          dio: d,
          refreshDio: refreshDio,
          storage: flaky,
          onSessionExpired: () => expiredCalls++,
        ),
      );
      a.onGet(
        '/api/secure',
        (s) => s.reply(401, {}),
        headers: {'Authorization': 'Bearer old'},
      );
      a.onGet(
        '/api/secure',
        (s) => s.reply(200, {'ok': true}),
        headers: {'Authorization': 'Bearer new'},
      );
      stubRefreshOk();

      await expectLater(
        d.get('/api/secure').timeout(const Duration(seconds: 2)),
        throwsA(isA<DioException>()),
      );
      expect(flaky.access, 'old');
      expect(expiredCalls, 0);

      flaky.failReads = false;
      final res = await d
          .get('/api/secure')
          .timeout(const Duration(seconds: 2));
      expect(res.statusCode, 200);
      expect(refreshCalls, 1);
    },
  );

  test('SecureTokenStorage caches in memory and clears everything', () async {
    const channel = MethodChannel(
      'plugins.it_nomads.com/flutter_secure_storage',
    );
    final store = <String, String>{};
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          final args = (call.arguments as Map?) ?? {};
          switch (call.method) {
            case 'read':
              return store[args['key']];
            case 'write':
              store[args['key'] as String] = args['value'] as String;
              return null;
            case 'deleteAll':
              store.clear();
              return null;
          }
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );

    final s = SecureTokenStorage();
    await s.saveSession({
      'accessToken': 'a',
      'refreshToken': 'r',
      'userId': 1,
      'email': 'e@x.com',
      'role': 'INDIVIDUAL',
      'storeId': 5,
    });
    expect(await s.readAccessToken(), 'a');
    expect(store['access_token'], 'a');
    expect((await SecureTokenStorage().readUserMeta())?['storeId'], 5);

    await s.clear();
    expect(await s.readAccessToken(), isNull);
    expect(await s.readRefreshToken(), isNull);
    expect(store, isEmpty);
  });
}

class _FlakyStorage extends FakeTokenStorage {
  bool failReads = true;
  _FlakyStorage({super.access, super.refresh});

  @override
  Future<String?> readRefreshToken() async {
    if (failReads) throw StateError('storage down');
    return super.readRefreshToken();
  }
}
