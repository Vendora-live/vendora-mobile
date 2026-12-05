import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/cart.dart';
import '../../../core/services/cart_service.dart';
import 'auth_provider.dart';

/// Cart of the signed-in user (`null` data = signed out or cleared).
/// Watches the user id, so login / logout / session expiry rebuilds it and the
/// previous user's cart never leaks.
class CartNotifier extends AsyncNotifier<Cart?> {
  CartService get _service => ref.read(cartServiceProvider);

  @override
  Future<Cart?> build() async {
    final userId = ref.watch(authProvider.select((u) => u?.userId));
    if (userId == null) return null;
    return _service.getCart();
  }

  /// (Re)loads the cart; failures end up in [state] as AsyncError.
  Future<void> load() async {
    final userId = _userId;
    if (userId == null) {
      state = const AsyncData(null);
      return;
    }
    state = const AsyncLoading<Cart?>().copyWithPrevious(state);
    final result = await AsyncValue.guard(_service.getCart);
    if (userId == _userId) state = result;
  }

  Future<void> addItem(int productId, int quantity) =>
      _mutate(() => _service.addToCart(productId, quantity));

  Future<void> updateItem(int itemId, int quantity) =>
      _mutate(() => _service.updateItem(itemId, quantity));

  Future<void> removeItem(int itemId) =>
      _mutate(() => _service.removeItem(itemId));

  Future<void> applyCoupon(String code) =>
      _mutate(() => _service.applyCoupon(code));

  Future<void> removeCoupon() => _mutate(_service.removeCoupon);

  Future<void> clear() => _mutate(() async {
    await _service.clearCart();
    return null;
  });

  int? get _userId => ref.read(authProvider)?.userId;

  /// Keeps the previous cart visible while in flight; on failure restores it
  /// and rethrows so the caller can show the error. If the user changed while
  /// in flight, the result is dropped so it can't leak into the new session.
  Future<void> _mutate(Future<Cart?> Function() action) async {
    final userId = _userId;
    final previous = state;
    state = const AsyncLoading<Cart?>().copyWithPrevious(previous);
    try {
      final result = await action();
      if (userId == _userId) state = AsyncData(result);
    } catch (_) {
      if (userId == _userId) state = previous;
      rethrow;
    }
  }
}

final cartProvider = AsyncNotifierProvider<CartNotifier, Cart?>(
  CartNotifier.new,
);

final cartItemCountProvider = Provider<int>((ref) {
  return ref.watch(cartProvider).valueOrNull?.itemCount ?? 0;
});
