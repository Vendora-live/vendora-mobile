import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/two_factor.dart';
import '../../../core/services/two_factor_service.dart';

/// 2FA status of the signed-in user. Every successful action updates the state
/// locally (no refetch), so a failed refresh can't hide a completed action.
class TwoFactorNotifier extends AutoDisposeAsyncNotifier<TwoFactorStatus> {
  TwoFactorService get _service => ref.read(twoFactorServiceProvider);

  @override
  Future<TwoFactorStatus> build() => _service.status();

  Future<void> reload() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_service.status);
  }

  Future<TwoFactorSetup> setup() => _service.setup();

  /// Returns the recovery codes (shown once).
  Future<List<String>> enable(String code) async {
    final codes = await _service.enable(code);
    state = AsyncData(
      TwoFactorStatus(enabled: true, recoveryCodesLeft: codes.length),
    );
    return codes;
  }

  Future<List<String>> regenerate(String code) async {
    final codes = await _service.regenerate(code);
    state = AsyncData(
      TwoFactorStatus(enabled: true, recoveryCodesLeft: codes.length),
    );
    return codes;
  }

  Future<void> disable(String code) async {
    await _service.disable(code);
    state = const AsyncData(TwoFactorStatus(enabled: false));
  }
}

final twoFactorProvider =
    AsyncNotifierProvider.autoDispose<TwoFactorNotifier, TwoFactorStatus>(
      TwoFactorNotifier.new,
    );
