import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/refund.dart';
import '../../../core/services/seller_service.dart';
import '../../shared/providers/auth_provider.dart';

const _pageSize = 50;

/// Every refund request of the signed-in seller's store (all pages), so the
/// screen can show pending ones first. Auto-disposed: a revisit re-fetches.
final sellerRefundsProvider = FutureProvider.autoDispose<List<RefundRequest>>((
  ref,
) async {
  final storeId = ref.watch(authProvider.select((u) => u!.storeId!));
  final service = ref.watch(sellerServiceProvider);
  final all = <RefundRequest>[];
  var page = 0;
  while (true) {
    final result = await service.getStoreRefunds(
      storeId,
      page: page,
      size: _pageSize,
    );
    all.addAll(result.content);
    page++;
    if (page >= result.totalPages) return all;
  }
});
