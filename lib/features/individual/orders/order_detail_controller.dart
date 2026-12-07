import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/order.dart';
import '../../../core/services/order_service.dart';
import '../../shared/providers/auth_provider.dart';

class OrderDetailController extends AutoDisposeFamilyAsyncNotifier<Order, int> {
  @override
  Future<Order> build(int arg) {
    // User-scoped: rebuilds on login/logout/session expiry.
    ref.watch(authProvider.select((u) => u?.userId));
    return ref.read(orderServiceProvider).getOrder(arg);
  }
}

/// Auto-dispose: the seller moves orders on (shipped, delivered) while the
/// buyer is elsewhere, so every visit fetches the current status.
final orderDetailProvider = AsyncNotifierProvider.autoDispose
    .family<OrderDetailController, Order, int>(OrderDetailController.new);
