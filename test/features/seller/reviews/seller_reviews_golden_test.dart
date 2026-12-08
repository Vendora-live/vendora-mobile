import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/api_response.dart';
import 'package:vendora_mobile/core/models/review.dart';
import 'package:vendora_mobile/core/services/store_service.dart';
import 'package:vendora_mobile/core/services/seller_service.dart';
import 'package:vendora_mobile/features/seller/reviews/seller_reviews_screen.dart';
import 'package:vendora_mobile/core/theme/seller_theme.dart';
import 'package:vendora_mobile/features/shared/providers/auth_provider.dart';

import '../../../support/screen_golden.dart';
import '../../../support/signed_in.dart';

class _MockSellerService extends Mock implements SellerService {}

Review _r(int id) => Review(
  id: id,
  productId: 9,
  reviewerName: 'A*** B***',
  starRating: 5 - id % 2,
  commentText: 'Fast shipping and exactly as described.',
  createdAt: DateTime(2026, 12, 1),
);

class _MockStoreService extends Mock implements StoreService {}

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
  final stores = _MockStoreService();
  when(
    () => service.getProductReviews(
      7,
      page: any(named: 'page'),
      size: any(named: 'size'),
    ),
  ).thenAnswer(
    (_) async => PageableResponse(
      content: [_r(1), _r(2), _r(3)],
      totalPages: 1,
      totalElements: 3,
      pageNumber: 0,
    ),
  );

  screenGolden(
    'seller_reviews_screen',
    overrides: [
      sellerServiceProvider.overrideWithValue(service),
      storeServiceProvider.overrideWithValue(stores),
      ...signedInOverrides(role: 'CORPORATE', storeId: 7),
    ],
    home: () => Builder(
      builder: (context) => Theme(
        data: sellerTheme(Theme.of(context)),
        child: const _AuthReady(child: SellerReviewsScreen()),
      ),
    ),
  );
}
