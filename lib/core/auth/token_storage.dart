import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract class TokenStorage {
  Future<String?> readAccessToken();
  Future<String?> readRefreshToken();
  Future<Map<String, dynamic>?> readUserMeta();

  /// Stores tokens + user meta from a login / verify-totp payload.
  Future<void> saveSession(Map<String, dynamic> payload);

  /// Replaces tokens only (token refresh); user meta is left untouched.
  Future<void> updateTokens(String? accessToken, String? refreshToken);

  Future<void> clear();
}

const kAccessToken = 'access_token';
const kRefreshToken = 'refresh_token';
const kUserMeta = 'user_meta';

/// flutter_secure_storage + in-memory cache (available immediately after
/// login, avoids secure-storage async timing issues).
class SecureTokenStorage implements TokenStorage {
  final FlutterSecureStorage _storage;
  String? _memAccess;
  String? _memRefresh;

  SecureTokenStorage([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  @override
  Future<String?> readAccessToken() async =>
      _memAccess ?? await _storage.read(key: kAccessToken);

  @override
  Future<String?> readRefreshToken() async =>
      _memRefresh ?? await _storage.read(key: kRefreshToken);

  @override
  Future<Map<String, dynamic>?> readUserMeta() async {
    final raw = await _storage.read(key: kUserMeta);
    if (raw == null) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveSession(Map<String, dynamic> payload) async {
    await updateTokens(
      payload['accessToken'] as String?,
      payload['refreshToken'] as String?,
    );
    await _storage.write(
      key: kUserMeta,
      value: jsonEncode({
        'userId': payload['userId'],
        'email': payload['email'],
        'role': payload['role'],
        'storeId': payload['storeId'],
      }),
    );
  }

  @override
  Future<void> updateTokens(String? accessToken, String? refreshToken) async {
    _memAccess = accessToken;
    _memRefresh = refreshToken;
    await _storage.write(key: kAccessToken, value: accessToken);
    await _storage.write(key: kRefreshToken, value: refreshToken);
  }

  @override
  Future<void> clear() async {
    _memAccess = null;
    _memRefresh = null;
    await _storage.deleteAll();
  }
}

final tokenStorageProvider = Provider<TokenStorage>(
  (ref) => SecureTokenStorage(),
);
