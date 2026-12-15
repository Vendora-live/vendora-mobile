import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/customer_profile.dart';
import '../../../core/services/profile_service.dart';
import 'auth_provider.dart';

/// The signed-in user's customer profile; null when it can't be loaded
/// (e.g. a seller without a profile row yet), so screens fall back to the
/// e-mail instead of showing an error.
final AutoDisposeFutureProvider<CustomerProfile?> myProfileProvider =
    FutureProvider.autoDispose<CustomerProfile?>((ref) async {
      // Reload when another user signs in; guests have no profile.
      final userId = ref.watch(authProvider.select((u) => u?.userId));
      if (userId == null) return null;
      try {
        return await ref.watch(profileServiceProvider).getMyProfile();
      } catch (_) {
        return null;
      }
    });
