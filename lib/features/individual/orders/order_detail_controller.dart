import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/order.dart';
import '../../../core/services/order_service.dart';
import '../../shared/providers/auth_provider.dart';

class OrderDetailController extends FamilyAsyncNotifier<Order, int> {
  @override
  Future<Order> build(int arg) {
    // User-scoped: rebuilds on login/logout/session expiry.
    ref.watch(authProvider.select((u) => u?.userId));
    return ref.read(orderServiceProvider).getOrder(arg);
  }
}

final orderDetailProvider =
    AsyncNotifierProvider.family<OrderDetailController, Order, int>(
      OrderDetailController.new,
    );
