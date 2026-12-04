import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/api_client.dart';
import '../api/app_exception.dart';
import '../api/endpoints.dart';
import '../auth/token_storage.dart';
import '../models/auth_response.dart';

final Provider<AuthService> authServiceProvider = Provider<AuthService>((ref) {
  return AuthService(ref.watch(dioProvider), ref.watch(tokenStorageProvider));
});

class AuthService {
  final Dio _dio;
  final TokenStorage _tokens;

  AuthService(this._dio, this._tokens);

  Future<AuthResponse> login(String email, String password) async {
    // HTTP errors propagate as DioException; screens map them with AppException.from.
    final response = await _dio.post(
      Endpoints.mobileLogin,
      data: {'email': email, 'password': password},
    );
    final body = response.data as Map<String, dynamic>;
    final payload = body['payload'] as Map<String, dynamic>?;
    if (payload == null) throw _failure(body);

    final auth = AuthResponse.fromJson(payload);
    if (!auth.requiresTwoFactor && auth.accessToken != null) {
      await _tokens.saveSession(payload);
    }
    return auth;
  }

  Future<void> register({
    required String email,
    required String password,
    int? age,
    String? city,
    String? state,
    String? country,
  }) async {
    final response = await _dio.post(
      Endpoints.register,
      data: {
        'email': email,
        'password': password,
        'age': ?age,
        if (city != null && city.isNotEmpty) 'city': city,
        if (state != null && state.isNotEmpty) 'state': state,
        if (country != null && country.isNotEmpty) 'country': country,
      },
    );
    final body = response.data as Map<String, dynamic>;
    final status = body['status'] as int? ?? 500;
    if (status != 200 && status != 201) {
      throw _failure(body);
    }
  }

  Future<AuthResponse> verifyTotp(String pendingToken, String code) async {
    final response = await _dio.post(
      Endpoints.mobileVerifyTotp,
      data: {'pendingToken': pendingToken, 'code': code},
    );
    final body = response.data as Map<String, dynamic>;
    final payload = body['payload'] as Map<String, dynamic>?;
    if (payload == null) throw _failure(body);

    final auth = AuthResponse.fromJson(payload);
    if (auth.accessToken != null) await _tokens.saveSession(payload);
    return auth;
  }

  Future<void> logout() async {
    try {
      final refreshToken = await _tokens.readRefreshToken();
      if (refreshToken != null) {
        await _dio.post(
          Endpoints.mobileLogout,
          data: {'refreshToken': refreshToken},
        );
      }
    } catch (_) {}
    await _tokens.clear();
  }

  /// A 2xx body without the expected payload: keep the backend message if any.
  static AppException _failure(Map<String, dynamic> body) {
    final message = body['errorMessage']?.toString();
    return message == null || message.isEmpty
        ? const UnknownException()
        : ValidationException(message);
  }
}
