import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/core/models/order.dart';
import 'package:vendora_mobile/features/shared/sheets/product_review_sheet.dart';
import 'package:vendora_mobile/features/shared/sheets/refund_sheet.dart';
import 'package:vendora_mobile/features/shared/sheets/store_review_sheet.dart';

import '../widgets/test_app.dart';

/// Wave 0 locks the entry-point signatures so any screen (product detail,
/// store detail, order detail) can open the same sheet. Tasks B, C and D
/// replace the bodies but keep these signatures and keys.
void main() {
  Future<Object?> open(
    WidgetTester t,
    Future<bool?> Function(BuildContext) show,
  ) async {
    Object? result = 'not-closed';
    await t.pumpWidget(
      ProviderScope(
        child: wrapApp(
          Builder(
            builder: (context) => TextButton(
              onPressed: () async => result = await show(context),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    return result;
  }

  testWidgets('showProductReviewSheet opens the product review sheet', (
    t,
  ) async {
    await open(
      t,
      (c) => showProductReviewSheet(c, productId: 7, productName: 'Kulaklık'),
    );
    expect(find.byKey(const Key('sheet.productReview')), findsOneWidget);
  });

  testWidgets('showStoreReviewSheet opens the store review sheet', (t) async {
    await open(
      t,
      (c) => showStoreReviewSheet(c, storeId: 2, storeName: 'TeknoMarket'),
    );
    expect(find.byKey(const Key('sheet.storeReview')), findsOneWidget);
  });

  testWidgets('showRefundSheet opens the refund sheet for an order item', (
    t,
  ) async {
    final item = OrderItem(
      id: 11,
      productId: 7,
      productName: 'Kulaklık',
      price: 1249.9,
      quantity: 1,
    );
    await open(t, (c) => showRefundSheet(c, item: item));
    expect(find.byKey(const Key('sheet.refund')), findsOneWidget);
  });

  testWidgets('dismissing a sheet returns null (nothing submitted)', (t) async {
    Object? result = 'not-closed';
    await t.pumpWidget(
      ProviderScope(
        child: wrapApp(
          Builder(
            builder: (context) => TextButton(
              onPressed: () async => result = await showStoreReviewSheet(
                context,
                storeId: 2,
                storeName: 'TeknoMarket',
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    // Tap the scrim above the sheet.
    await t.tapAt(const Offset(10, 10));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('sheet.storeReview')), findsNothing);
    expect(result, isNull);
  });
}
