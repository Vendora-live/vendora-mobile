import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/product.dart';
import '../../../core/services/seller_service.dart';
import '../../shared/providers/auth_provider.dart';

/// The store's products (first 100). Re-fetched every time the screen returns.
final sellerProductsProvider = FutureProvider.autoDispose<List<Product>>((
  ref,
) async {
  final storeId = ref.watch(authProvider)!.storeId!;
  final page = await ref.watch(sellerServiceProvider).getProducts(storeId);
  return page.content;
});
