import 'dart:async';
import 'package:dio/dio.dart';
import '../auth/token_storage.dart';
import 'endpoints.dart';

class AuthInterceptor extends Interceptor {
  /// Main client; used to replay the original request after a refresh.
  final Dio dio;

  /// Separate client (no AuthInterceptor) used only for the refresh call.
  final Dio refreshDio;
  final TokenStorage storage;
  final void Function() onSessionExpired;

  /// Single-flight: concurrent 401s share one refresh.
  Completer<String?>? _refreshing;

  AuthInterceptor({
    required this.dio,
    required this.refreshDio,
    required this.storage,
    required this.onSessionExpired,
  });

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await storage.readAccessToken();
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
      await _expireSession();
      handler.next(err);
      return;
    }

    final newAccess = await _refresh();
    if (newAccess == null) {
      handler.next(err);
      return;
    }

    final opts = err.requestOptions;
    opts.extra['isRetry'] = true;
    opts.headers['Authorization'] = 'Bearer $newAccess';
    try {
      handler.resolve(await dio.fetch(opts));
    } on DioException catch (e) {
      handler.next(e);
    }
  }

  /// Returns the new access token, or null when refresh was impossible/failed.
  Future<String?> _refresh() {
    final inFlight = _refreshing;
    if (inFlight != null) return inFlight.future;

    final completer = Completer<String?>();
    _refreshing = completer;
    _doRefresh().onError<Object>((_, _) => null).then((token) {
      _refreshing = null;
      completer.complete(token);
    });
    return completer.future;
  }

  Future<String?> _doRefresh() async {
    final refreshToken = await storage.readRefreshToken();
    if (refreshToken == null) return null;

    try {
      final response = await refreshDio.post(
        Endpoints.mobileRefresh,
        data: {'refreshToken': refreshToken},
      );
      final payload = response.data['payload'];
      if (payload == null) return null;
      final newAccess = payload['accessToken'] as String?;
      await storage.updateTokens(newAccess, payload['refreshToken'] as String?);
      return newAccess;
    } catch (e) {
      // Only an explicit 401 from the refresh endpoint invalidates the
      // session; network errors / timeouts / 5xx keep it.
      if (e is DioException && e.response?.statusCode == 401) {
        await _expireSession();
      }
      return null;
    }
  }

  Future<void> _expireSession() async {
    await storage.clear();
    onSessionExpired();
  }
}
