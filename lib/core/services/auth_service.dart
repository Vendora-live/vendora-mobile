import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../api/api_client.dart';
import '../api/auth_interceptor.dart';
import '../api/endpoints.dart';
import '../config/app_config.dart';
import '../models/auth_response.dart';

final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService(ref.watch(dioProvider));
});

class AuthService {
  final Dio _dio;

  AuthService(this._dio);

  Future<AuthResponse> login(String email, String password) async {
    final targetUrl = '${AppConfig.baseUrl}${Endpoints.mobileLogin}';
    debugPrint('[Auth] Login attempt → $targetUrl');
    try {
      final response = await _dio.post(Endpoints.mobileLogin, data: {
        'email': email,
        'password': password,
      });
      final body = response.data as Map<String, dynamic>;
      final payload = body['payload'] as Map<String, dynamic>?;
      if (payload == null) throw body['errorMessage'] ?? 'Login failed';

      final auth = AuthResponse.fromJson(payload);
      if (!auth.requiresTwoFactor && auth.accessToken != null) {
        await saveAuthTokens(payload);
      }
      return auth;
    } on DioException catch (e) {
      final type = e.type.name;
      final status = e.response?.statusCode;
      throw 'Bağlantı hatası ($type${status != null ? " $status" : ""})\nURL: $targetUrl';
    }
  }

  Future<void> register({
    required String email,
    required String password,
    int? age,
    String? city,
    String? state,
    String? country,
  }) async {
    final response = await _dio.post(Endpoints.register, data: {
      'email': email,
      'password': password,
      if (age != null) 'age': age,
      if (city != null && city.isNotEmpty) 'city': city,
      if (state != null && state.isNotEmpty) 'state': state,
      if (country != null && country.isNotEmpty) 'country': country,
    });
    final body = response.data as Map<String, dynamic>;
    final status = body['status'] as int? ?? 500;
    if (status != 200 && status != 201) {
      throw body['errorMessage'] ?? 'Registration failed';
    }
  }

  Future<AuthResponse> verifyTotp(String pendingToken, String code) async {
    final response = await _dio.post(Endpoints.mobileVerifyTotp, data: {
      'pendingToken': pendingToken,
      'code': code,
    });
    final body = response.data as Map<String, dynamic>;
    final payload = body['payload'] as Map<String, dynamic>?;
    if (payload == null) throw body['errorMessage'] ?? '2FA verification failed';

    final auth = AuthResponse.fromJson(payload);
    if (auth.accessToken != null) await saveAuthTokens(payload);
    return auth;
  }

  Future<void> logout() async {
    try {
      const storage = FlutterSecureStorage();
      final refreshToken = await storage.read(key: kRefreshToken);
      if (refreshToken != null) {
        await _dio.post(Endpoints.mobileLogout, data: {'refreshToken': refreshToken});
      }
    } catch (_) {}
    await clearAuthTokens();
  }
}
