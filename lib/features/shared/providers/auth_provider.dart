import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/auth/token_storage.dart';
import '../../../core/models/auth_response.dart';
import '../../../core/services/auth_service.dart';

int? _parseInt(dynamic v) {
  if (v == null) return null;
  if (v is int) return v;
  return int.tryParse(v.toString());
}

class AuthNotifier extends StateNotifier<UserMeta?> {
  final AuthService _service;
  final TokenStorage _tokens;
  late final Future<void> _initFuture;

  /// Runs while the session still works (push: takes this phone back).
  Future<void> Function()? beforeSignOut;

  AuthNotifier(this._service, this._tokens) : super(null) {
    _initFuture = _initialize();
  }

  /// Dışarıdan beklenebilen init future'ı.
  Future<void> get initFuture => _initFuture;

  Future<void> _initialize() async {
    final meta = await _tokens.readUserMeta();
    if (meta == null) return;
    state = UserMeta(
      userId: _parseInt(meta['userId']) ?? 0,
      email: meta['email']?.toString() ?? '',
      role: meta['role']?.toString() ?? '',
      storeId: _parseInt(meta['storeId']),
    );
  }

  Future<AuthResponse> login(String email, String password) async {
    final auth = await _service.login(email, password);
    if (!auth.requiresTwoFactor) {
      state = UserMeta(
        userId: auth.userId ?? 0,
        email: auth.email ?? '',
        role: auth.role ?? '',
        storeId: auth.storeId,
      );
    }
    return auth;
  }

  Future<AuthResponse> loginWithGoogle(String idToken) async {
    final auth = await _service.loginWithGoogle(idToken);
    if (!auth.requiresTwoFactor) {
      state = UserMeta(
        userId: auth.userId ?? 0,
        email: auth.email ?? '',
        role: auth.role ?? '',
        storeId: auth.storeId,
      );
    }
    return auth;
  }

  Future<AuthResponse> verifyTotp(String pendingToken, String code) async {
    final auth = await _service.verifyTotp(pendingToken, code);
    state = UserMeta(
      userId: auth.userId ?? 0,
      email: auth.email ?? '',
      role: auth.role ?? '',
      storeId: auth.storeId,
    );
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
    await _service.register(
      email: email,
      firstName: firstName,
      lastName: lastName,
      password: password,
      age: age,
      city: city,
      state: state,
      country: country,
    );
  }

  Future<void> logout() async {
    await beforeSignOut?.call();
    await _service.logout();
    state = null;
  }

  /// Token geçersizleştiğinde interceptor'dan çağrılır — API call yapmadan session temizler.
  void clearSession() => state = null;
}

final StateNotifierProvider<AuthNotifier, UserMeta?> authProvider =
    StateNotifierProvider<AuthNotifier, UserMeta?>((ref) {
      return AuthNotifier(
        ref.watch(authServiceProvider),
        ref.watch(tokenStorageProvider),
      );
    });

/// Init tamamlanana kadar AsyncLoading, sonra AsyncData`<void>`.
/// Router bunu bekler, init bitince refresh tetikler.
final authInitProvider = FutureProvider<void>((ref) {
  return ref.read(authProvider.notifier).initFuture;
});

final isLoggedInProvider = Provider<bool>(
  (ref) => ref.watch(authProvider) != null,
);
