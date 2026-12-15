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
    return _authFrom(response.data);
  }

  /// Exchanges a Google ID token for a session (or a 2FA pending token).
  Future<AuthResponse> loginWithGoogle(String idToken) async {
    final response = await _dio.post(
      Endpoints.mobileGoogle,
      data: {'idToken': idToken},
    );
    return _authFrom(response.data);
  }

  /// One-time code (60 s) the web app exchanges for a signed-in session.
  Future<String> createWebHandoff() async {
    final response = await _dio.post(Endpoints.mobileWebHandoff);
    final body = response.data as Map<String, dynamic>;
    final code = (body['payload'] as Map<String, dynamic>?)?['code'];
    if (code is! String || code.isEmpty) throw _failure(body);
    return code;
  }

  Future<AuthResponse> _authFrom(Object? data) async {
    final body = data as Map<String, dynamic>;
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
    required String firstName,
    required String lastName,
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
        'firstName': firstName,
        'lastName': lastName,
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

  /// Activates the account. An invalid, expired or used token is a 400 whose
  /// `errorKey` the screens read via `AppException.from`.
  Future<void> verifyEmail(String token) async {
    await _dio.get(Endpoints.verifyEmail, queryParameters: {'token': token});
  }

  /// Always 200 (no account enumeration); rate limited (429).
  Future<void> resendVerification(String email) async {
    await _dio.post(Endpoints.resendVerification, data: {'email': email});
  }

  Future<void> resetPassword(String token, String newPassword) async {
    await _dio.post(
      Endpoints.resetPassword,
      data: {'token': token, 'newPassword': newPassword},
    );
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
