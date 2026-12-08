import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/api_response.dart';
import 'package:vendora_mobile/core/models/refund.dart';
import 'package:vendora_mobile/core/services/seller_service.dart';
import 'package:vendora_mobile/features/seller/refunds/seller_refunds_screen.dart';
import 'package:vendora_mobile/core/theme/seller_theme.dart';
import 'package:vendora_mobile/features/shared/providers/auth_provider.dart';

import '../../../support/screen_golden.dart';
import '../../../support/signed_in.dart';

class _MockSellerService extends Mock implements SellerService {}

RefundRequest _r(int id, RefundStatus s, {String? rejection}) => RefundRequest(
  id: id,
  orderItemId: id,
  productName: 'Wireless headphones $id',
  subOrderId: 500 + id,
  storeName: 'Store',
  reason: 'Item arrived damaged',
  status: s,
  rejectionReason: rejection,
  refundAmount: 349.9,
);

/// Waits for the stored session before building the screen.
class _AuthReady extends ConsumerWidget {
  const _AuthReady({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(authInitProvider).hasValue ? child : const SizedBox.shrink();
}

void main() {
  final service = _MockSellerService();
  when(
    () => service.getStoreRefunds(
      7,
      page: any(named: 'page'),
      size: any(named: 'size'),
    ),
  ).thenAnswer(
    (_) async => PageableResponse(
      content: [
        _r(1, RefundStatus.PENDING),
        _r(2, RefundStatus.PENDING),
        _r(3, RefundStatus.REJECTED, rejection: 'Used item'),
      ],
      totalPages: 1,
      totalElements: 3,
      pageNumber: 0,
    ),
  );

  screenGolden(
    'seller_refunds_screen',
    overrides: [
      sellerServiceProvider.overrideWithValue(service),
      ...signedInOverrides(role: 'CORPORATE', storeId: 7),
    ],
    home: () => Builder(
      builder: (context) => Theme(
        data: sellerTheme(Theme.of(context)),
        child: const _AuthReady(child: SellerRefundsScreen()),
      ),
    ),
  );
}
