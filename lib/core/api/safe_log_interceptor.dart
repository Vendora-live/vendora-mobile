import 'package:dio/dio.dart';

/// Debug logger that never prints request headers, and prints only
/// method/path/status for `/api/auth/*` (no bodies: passwords, tokens).
class SafeLogInterceptor extends Interceptor {
  final void Function(Object) _logPrint;
  late final LogInterceptor _inner;

  SafeLogInterceptor({void Function(Object)? logPrint})
    : _logPrint = logPrint ?? print {
    _inner = LogInterceptor(
      requestBody: true,
      responseBody: true,
      requestHeader: false,
      responseHeader: false,
      error: true,
      logPrint: _logPrint,
    );
  }

  bool _isAuth(RequestOptions o) => o.path.contains('/api/auth/');

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (_isAuth(options)) {
      _logPrint('--> ${options.method} ${options.path}');
      handler.next(options);
    } else {
      _inner.onRequest(options, handler);
    }
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    if (_isAuth(response.requestOptions)) {
      _logPrint('<-- ${response.statusCode} ${response.requestOptions.path}');
      handler.next(response);
    } else {
      _inner.onResponse(response, handler);
    }
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (_isAuth(err.requestOptions)) {
      _logPrint(
        '<-- ${err.response?.statusCode ?? err.type.name} ${err.requestOptions.path}',
      );
      handler.next(err);
    } else {
      _inner.onError(err, handler);
    }
  }
}
