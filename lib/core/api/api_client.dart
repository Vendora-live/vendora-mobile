import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/shared/providers/auth_provider.dart';
import '../auth/token_storage.dart';
import 'auth_interceptor.dart';
import 'endpoints.dart';
import 'safe_log_interceptor.dart';

BaseOptions _baseOptions() => BaseOptions(
  baseUrl: Endpoints.baseUrl,
  connectTimeout: const Duration(seconds: 15),
  receiveTimeout: const Duration(seconds: 15),
  headers: {'Content-Type': 'application/json'},
);

/// Plain client for the refresh call: same base URL, no AuthInterceptor.
final refreshDioProvider = Provider<Dio>((ref) => Dio(_baseOptions()));

final Provider<Dio> dioProvider = Provider<Dio>((ref) {
  final dio = Dio(_baseOptions());

  dio.interceptors.add(
    AuthInterceptor(
      dio: dio,
      refreshDio: ref.read(refreshDioProvider),
      storage: ref.read(tokenStorageProvider),
      onSessionExpired: () {
        try {
          ref.read(authProvider.notifier).clearSession();
        } catch (_) {}
      },
    ),
  );
  if (kDebugMode) dio.interceptors.add(SafeLogInterceptor());

  return dio;
});
