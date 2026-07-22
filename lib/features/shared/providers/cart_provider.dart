import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/cart.dart';
import '../../../core/services/cart_service.dart';

class CartNotifier extends StateNotifier<Cart?> {
  final CartService _service;

  CartNotifier(this._service) : super(null);

  Future<void> load() async {
    try {
      state = await _service.getCart();
    } catch (_) {
      state = null;
    }
  }

  Future<void> addItem(int productId, int quantity) async {
    state = await _service.addToCart(productId, quantity);
  }

  Future<void> updateItem(int itemId, int quantity) async {
    state = await _service.updateItem(itemId, quantity);
  }

  Future<void> removeItem(int itemId) async {
    state = await _service.removeItem(itemId);
  }

  Future<void> clear() async {
    await _service.clearCart();
    state = null;
  }
}

final cartProvider = StateNotifierProvider<CartNotifier, Cart?>((ref) {
  return CartNotifier(ref.watch(cartServiceProvider));
});

final cartItemCountProvider = Provider<int>((ref) {
  return ref.watch(cartProvider)?.itemCount ?? 0;
});
