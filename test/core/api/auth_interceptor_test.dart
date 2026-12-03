import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:vendora_mobile/core/api/auth_interceptor.dart';

/// Fake token storage: the interceptor uses a top-level `FlutterSecureStorage`
/// (not injectable), so we back its platform channel with an in-memory map.
const _channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
final Map<String, String> _store = {};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ProviderContainer container;
  late Dio dio;
  late DioAdapter adapter;

  setUp(() async {
    _store.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async {
      final args = (call.arguments as Map?) ?? {};
      switch (call.method) {
        case 'read':
          return _store[args['key']];
        case 'write':
          _store[args['key'] as String] = args['value'] as String;
          return null;
        case 'delete':
          _store.remove(args['key']);
          return null;
        case 'deleteAll':
          _store.clear();
          return null;
        case 'containsKey':
          return _store.containsKey(args['key']);
        case 'readAll':
          return Map<String, String>.from(_store);
      }
      return null;
    });
    await clearAuthTokens(); // reset the module-level in-memory cache

    container = ProviderContainer();
    addTearDown(container.dispose);
    final refProvider = Provider<Ref>((ref) => ref);
    dio = Dio(BaseOptions(baseUrl: 'http://test.local'));
    adapter = DioAdapter(dio: dio);
    dio.httpClientAdapter = adapter;
    dio.interceptors.add(AuthInterceptor(dio, container.read(refProvider)));
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);
  });

  test('adds Authorization: Bearer <token> when a token is stored', () async {
    await saveAuthTokens({'accessToken': 'abc123', 'refreshToken': 'r1'});
    adapter.onGet(
      '/api/ping',
      (server) => server.reply(200, {'ok': true}),
      headers: {'Authorization': 'Bearer abc123'},
    );

    final res = await dio.get('/api/ping');

    expect(res.statusCode, 200);
    expect(res.requestOptions.headers['Authorization'], 'Bearer abc123');
  });

  test('sends no Authorization header when no token exists', () async {
    adapter.onGet('/api/ping', (server) => server.reply(200, {'ok': true}));

    final res = await dio.get('/api/ping');

    expect(res.requestOptions.headers.containsKey('Authorization'), isFalse);
  });

  test('401 with no refresh token passes the error through, no refresh call',
      () async {
    adapter.onGet('/api/secure', (server) => server.reply(401, {}));

    await expectLater(
      dio.get('/api/secure'),
      throwsA(isA<DioException>()
          .having((e) => e.response?.statusCode, 'status', 401)),
    );
  });

  test('401 on an already-retried request clears stored tokens', () async {
    await saveAuthTokens({'accessToken': 'old', 'refreshToken': 'r1'});
    adapter.onGet('/api/secure', (server) => server.reply(401, {}));

    await expectLater(
      dio.get('/api/secure', options: Options(extra: {'isRetry': true})),
      throwsA(isA<DioException>()),
    );

    expect(await getAccessToken(), isNull);
    expect(await getRefreshToken(), isNull);
    expect(_store, isEmpty);
  });

  // NOT TESTABLE without refactoring (Phase 1): "on 401 call
  // /api/auth/mobile/refresh once and retry". onError builds its own
  // `Dio(BaseOptions(baseUrl: Endpoints.baseUrl))` inline, so the refresh
  // request cannot be routed to http_mock_adapter and would hit the real
  // network (localhost:8080). Tokens/storage are also top-level globals.
}
