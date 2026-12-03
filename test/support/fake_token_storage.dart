import 'package:vendora_mobile/core/auth/token_storage.dart';

class FakeTokenStorage implements TokenStorage {
  String? access;
  String? refresh;
  Map<String, dynamic>? meta;
  int clearCalls = 0;

  FakeTokenStorage({this.access, this.refresh});

  @override
  Future<String?> readAccessToken() async => access;
  @override
  Future<String?> readRefreshToken() async => refresh;
  @override
  Future<Map<String, dynamic>?> readUserMeta() async => meta;
  @override
  Future<void> saveSession(Map<String, dynamic> payload) async {
    access = payload['accessToken'] as String?;
    refresh = payload['refreshToken'] as String?;
    meta = {'email': payload['email']};
  }

  @override
  Future<void> updateTokens(String? accessToken, String? refreshToken) async {
    access = accessToken;
    refresh = refreshToken;
  }

  @override
  Future<void> clear() async {
    clearCalls++;
    access = null;
    refresh = null;
    meta = null;
  }
}
