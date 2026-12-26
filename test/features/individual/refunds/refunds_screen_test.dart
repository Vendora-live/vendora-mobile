import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/api_response.dart';
import 'package:vendora_mobile/core/models/refund.dart';
import 'package:vendora_mobile/core/services/refund_service.dart';
import 'package:vendora_mobile/features/individual/refunds/refund_status_badge.dart';
import 'package:vendora_mobile/features/individual/refunds/refunds_screen.dart';
import 'package:vendora_mobile/features/shared/widgets/empty_state.dart';
import 'package:vendora_mobile/features/shared/widgets/error_retry_view.dart';
import 'package:vendora_mobile/features/shared/widgets/price_text.dart';
import 'package:vendora_mobile/features/shared/widgets/skeleton.dart';

import '../../../support/signed_in.dart';
import '../../shared/widgets/test_app.dart';

class MockRefundService extends Mock implements RefundService {}

RefundRequest _r(int id, RefundStatus s, {String? rejection}) => RefundRequest(
  id: id,
  orderItemId: id * 10,
  productName: 'Product $id',
  storeName: 'Store $id',
  masterOrderId: 100 + id,
  reason: 'Broken',
  status: s,
  rejectionReason: rejection,
  refundAmount: 199.5,
);

PageableResponse<RefundRequest> _page(List<RefundRequest> items) =>
    PageableResponse(
      content: items,
      totalPages: 1,
      totalElements: items.length,
      pageNumber: 0,
    );

void main() {
  late MockRefundService service;
  setUp(() => service = MockRefundService());

  Future<void> pump(WidgetTester t) => t.pumpWidget(
    ProviderScope(
      overrides: [
        ...signedInOverrides(),
        refundServiceProvider.overrideWithValue(service),
      ],
      child: wrapApp(const RefundsScreen()),
    ),
  );

  testWidgets('shows skeletons while loading', (t) async {
    final c = Completer<PageableResponse<RefundRequest>>();
    when(() => service.getMyRefunds(page: 0)).thenAnswer((_) => c.future);
    await pump(t);
    expect(find.byType(Skeleton), findsWidgets);
    c.complete(_page([_r(1, RefundStatus.PENDING)]));
    await t.pumpAndSettle();
    expect(find.byType(Skeleton), findsNothing);
  });

  testWidgets('data: product, store, amount, status and rejection reason', (
    t,
  ) async {
    when(() => service.getMyRefunds(page: 0)).thenAnswer(
      (_) async => _page([
        _r(1, RefundStatus.PENDING),
        _r(2, RefundStatus.REJECTED, rejection: 'Used item'),
      ]),
    );
    await pump(t);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('refund-card-1')), findsOneWidget);
    expect(find.text('Product 1'), findsOneWidget);
    expect(find.textContaining('Store 1'), findsOneWidget);
    expect(find.byType(PriceText), findsNWidgets(2));
    expect(find.byType(RefundStatusBadge), findsNWidgets(2));
    expect(find.textContaining('Used item'), findsOneWidget);
    expect(find.textContaining('Broken'), findsNWidgets(2));
  });

  testWidgets('an approved refund says the money is on its way', (t) async {
    when(
      () => service.getMyRefunds(page: 0),
    ).thenAnswer((_) async => _page([_r(1, RefundStatus.APPROVED)]));
    await pump(t);
    await t.pumpAndSettle();
    expect(find.text('refunds.approvedNote'), findsOneWidget);
  });

  testWidgets('empty list shows the empty state', (t) async {
    when(
      () => service.getMyRefunds(page: 0),
    ).thenAnswer((_) async => _page([]));
    await pump(t);
    await t.pumpAndSettle();
    expect(find.byType(EmptyState), findsOneWidget);
    expect(find.text('refunds.empty'), findsOneWidget);
  });

  testWidgets('error shows retry and retry refetches', (t) async {
    when(() => service.getMyRefunds(page: 0)).thenThrow(Exception('SECRET'));
    await pump(t);
    await t.pumpAndSettle();
    expect(find.byType(ErrorRetryView), findsOneWidget);
    expect(find.textContaining('SECRET'), findsNothing);

    when(
      () => service.getMyRefunds(page: 0),
    ).thenAnswer((_) async => _page([_r(3, RefundStatus.REFUNDED)]));
    await t.tap(find.byType(FilledButton));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('refund-card-3')), findsOneWidget);
  });
}
