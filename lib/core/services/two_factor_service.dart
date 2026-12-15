import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/api_client.dart';
import '../api/app_exception.dart';
import '../api/endpoints.dart';
import '../models/two_factor.dart';

final twoFactorServiceProvider = Provider<TwoFactorService>((ref) {
  return TwoFactorService(ref.watch(dioProvider));
});

/// Authenticator-app 2FA for the signed-in user (`/api/users/2fa/*`).
/// `code` is a 6-digit TOTP; [disable] also accepts a recovery code,
/// [regenerate] accepts only the authenticator code.
class TwoFactorService {
  final Dio _dio;

  TwoFactorService(this._dio);

  Future<TwoFactorStatus> status() async {
    final response = await _dio.get(Endpoints.twoFactorStatus);
    return TwoFactorStatus.fromJson(_map(response.data));
  }

  Future<TwoFactorSetup> setup() async {
    final response = await _dio.get(Endpoints.twoFactorSetup);
    return TwoFactorSetup.fromJson(_map(response.data));
  }

  Future<List<String>> enable(String code) async {
    final response = await _dio.post(
      Endpoints.twoFactorEnable,
      data: {'code': code},
    );
    return _codes(response.data);
  }

  Future<List<String>> regenerate(String code) async {
    final response = await _dio.post(
      Endpoints.twoFactorRecoveryCodes,
      data: {'code': code},
    );
    return _codes(response.data);
  }

  Future<void> disable(String code) async {
    await _dio.post(Endpoints.twoFactorDisable, data: {'code': code});
  }

  static Map<String, dynamic> _map(Object? data) {
    final payload = data is Map<String, dynamic> ? data['payload'] : null;
    if (payload is! Map<String, dynamic>) throw const UnknownException();
    return payload;
  }

  static List<String> _codes(Object? data) {
    final codes = _map(data)['recoveryCodes'];
    if (codes is! List) throw const UnknownException();
    return codes.map((c) => c.toString()).toList();
  }
}
