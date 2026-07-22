import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../features/shared/providers/auth_provider.dart';
import 'endpoints.dart';

const _storage = FlutterSecureStorage();

const kAccessToken  = 'access_token';
const kRefreshToken = 'refresh_token';
const kUserMeta     = 'user_meta';

// In-memory token cache — login sonrası anında erişilebilir,
// flutter_secure_storage async timing sorununu önler.
String? _memAccessToken;
String? _memRefreshToken;

class AuthInterceptor extends Interceptor {
  final Dio dio;
  final Ref ref;

  AuthInterceptor(this.dio, this.ref);

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    // In-memory'de varsa onu kullan, yoksa storage'dan oku
    final token = _memAccessToken ?? await _storage.read(key: kAccessToken);
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response?.statusCode != 401) {
      handler.next(err);
      return;
    }

    if (err.requestOptions.extra['isRetry'] == true) {
      await _clearTokens();
      handler.next(err);
      return;
    }

    // 401 → token yenile
    final refreshToken = _memRefreshToken ?? await _storage.read(key: kRefreshToken);
    if (refreshToken == null) {
      // Token yok — session temizleme, sadece 401'i geçir
      handler.next(err);
      return;
    }

    try {
      final refreshDio = Dio(BaseOptions(baseUrl: Endpoints.baseUrl));
      final response = await refreshDio.post(
        Endpoints.mobileRefresh,
        data: {'refreshToken': refreshToken},
      );

      final payload = response.data['payload'];
      if (payload != null) {
        final newAccess  = payload['accessToken']  as String?;
        final newRefresh = payload['refreshToken'] as String?;

        // In-memory güncelle
        _memAccessToken  = newAccess;
        _memRefreshToken = newRefresh;

        // Storage güncelle
        await _storage.write(key: kAccessToken,  value: newAccess);
        await _storage.write(key: kRefreshToken, value: newRefresh);
        if (payload['email'] != null) {
          await _storage.write(key: kUserMeta, value: _buildUserMeta(payload));
        }

        // Orijinal isteği yeni token ile tekrarla
        final opts = err.requestOptions;
        opts.extra['isRetry'] = true;
        opts.headers['Authorization'] = 'Bearer $newAccess';

        final retryResponse = await dio.fetch(opts);
        handler.resolve(retryResponse);
        return;
      }
    } catch (e) {
      // Yalnızca refresh endpoint'i açıkça 401 dönerse session geçersiz sayılır.
      // Bağlantı hatası / 404 / timeout gibi durumlarda session sıfırlanmaz.
      if (e is DioException && e.response?.statusCode == 401) {
        await _clearTokens();
      }
    }

    handler.next(err);
  }

  Future<void> _clearTokens() async {
    _memAccessToken  = null;
    _memRefreshToken = null;
    await _storage.deleteAll();
    try { ref.read(authProvider.notifier).clearSession(); } catch (_) {}
  }

  String _buildUserMeta(Map<String, dynamic> p) {
    return jsonEncode({
      'userId':  p['userId'],
      'email':   p['email'],
      'role':    p['role'],
    });
  }
}

// ─── Helpers ─────────────────────────────────────────────────────────────────

Future<void> saveAuthTokens(Map<String, dynamic> payload) async {
  final access  = payload['accessToken']  as String?;
  final refresh = payload['refreshToken'] as String?;

  // In-memory cache — anında erişilebilir
  _memAccessToken  = access;
  _memRefreshToken = refresh;

  // Persistent storage — uygulama yeniden başladığında okunur
  await _storage.write(key: kAccessToken,  value: access);
  await _storage.write(key: kRefreshToken, value: refresh);
  await _storage.write(
    key: kUserMeta,
    value: jsonEncode({
      'userId':  payload['userId'],
      'email':   payload['email'],
      'role':    payload['role'],
      'storeId': payload['storeId'],
    }),
  );
}

Future<void> clearAuthTokens() async {
  _memAccessToken  = null;
  _memRefreshToken = null;
  await const FlutterSecureStorage().deleteAll();
}

Future<String?> getAccessToken()  async => _memAccessToken  ?? await _storage.read(key: kAccessToken);
Future<String?> getRefreshToken() async => _memRefreshToken ?? await _storage.read(key: kRefreshToken);

Future<Map<String, dynamic>?> getUserMeta() async {
  final raw = await _storage.read(key: kUserMeta);
  if (raw == null) return null;
  try {
    return jsonDecode(raw) as Map<String, dynamic>;
  } catch (_) {
    return null;
  }
}
