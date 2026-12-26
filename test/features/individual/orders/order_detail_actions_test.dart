import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/api_response.dart';
import 'package:vendora_mobile/core/models/order.dart';
import 'package:vendora_mobile/core/models/refund.dart';
import 'package:vendora_mobile/core/models/shipment.dart';
import 'package:vendora_mobile/core/services/order_service.dart';
import 'package:vendora_mobile/core/services/refund_service.dart';
import 'package:vendora_mobile/core/services/review_service.dart';
import 'package:vendora_mobile/core/services/store_service.dart';
import 'package:vendora_mobile/core/services/shipment_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/features/individual/orders/order_detail_controller.dart';
import 'package:vendora_mobile/features/individual/orders/order_detail_screen.dart';
import 'package:vendora_mobile/features/individual/refunds/refund_status_badge.dart';
import 'package:vendora_mobile/features/shared/sheets/product_review_sheet.dart';

import '../../../support/signed_in.dart';

class MockOrderService extends Mock implements OrderService {}

class MockRefundService extends Mock implements RefundService {}

class MockShipmentService extends Mock implements ShipmentService {}

class MockReviewService extends Mock implements ReviewService {}

class MockStoreService extends Mock implements StoreService {}

String _iso(DateTime d) => d.toIso8601String();

OrderItem _item(int id) => OrderItem(
  id: id,
  productId: id + 100,
  productName: 'Item $id',
  price: 10,
  quantity: 1,
);

Order _sub(
  int id,
  OrderStatus status,
  List<int> items, {
  int? storeId = 4,
  String storeName = 'TeknoMarket',
  DateTime? deliveredAt,
}) => Order(
  id: id,
  status: status,
  grandTotal: 10,
  createdAt: '2026-12-01',
  storeId: storeId,
  storeName: storeName,
  deliveredAt: deliveredAt == null ? null : _iso(deliveredAt),
  items: items.map(_item).toList(),
);

Order _master(List<Order> subs) => Order(
  id: 1,
  status: OrderStatus.PARTIALLY_DELIVERED,
  grandTotal: 30,
  createdAt: '2026-12-01',
  subOrders: subs,
);

PageableResponse<RefundRequest> _refunds(List<RefundRequest> r) =>
    PageableResponse(
      content: r,
      totalPages: 1,
      totalElements: r.length,
      pageNumber: 0,
    );

RefundRequest _refund(int itemId, RefundStatus s) => RefundRequest(
  id: itemId,
  orderItemId: itemId,
  productName: 'Item $itemId',
  storeName: 'TeknoMarket',
  reason: 'r',
  status: s,
  refundAmount: 10,
);

Shipment _shipment(String n, ShipmentStatus s) => Shipment(
  id: 1,
  trackingNumber: n,
  warehouse: 'W',
  mode: 'STANDARD',
  status: s,
);

void main() {
  late MockOrderService orders;
  late MockRefundService refunds;
  late MockShipmentService shipments;
  late MockReviewService reviews;
  late MockStoreService stores;

  setUp(() {
    orders = MockOrderService();
    refunds = MockRefundService();
    shipments = MockShipmentService();
    reviews = MockReviewService();
    stores = MockStoreService();
    when(
      () => reviews.getMyReviewedProductIds(),
    ).thenAnswer((_) async => <int>{});
    when(() => stores.getMyReviewedStoreIds()).thenAnswer((_) async => <int>{});
    when(
      () => refunds.getMyRefunds(
        page: any(named: 'page'),
        size: any(named: 'size'),
      ),
    ).thenAnswer((_) async => _refunds([]));
    when(() => shipments.getByOrder(any())).thenAnswer((_) async => null);
  });

  Future<void> pump(
    WidgetTester t,
    Order order, {
    bool openReview = false,
  }) async {
    when(() => orders.getOrder(1)).thenAnswer((_) async => order);
    final router = GoRouter(
      initialLocation: '/individual/orders/1',
      routes: [
        GoRoute(
          path: '/individual/orders/:id',
          builder: (_, _) =>
              OrderDetailScreen(orderId: 1, openReview: openReview),
        ),
        GoRoute(
          path: '/individual/track/:n',
          builder: (_, s) => Text('TRACK ${s.pathParameters['n']}'),
        ),
        GoRoute(
          path: '/individual/products/:id',
          builder: (_, s) => Text('PRODUCT ${s.pathParameters['id']}'),
        ),
      ],
    );
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          ...signedInOverrides(),
          orderServiceProvider.overrideWithValue(orders),
          refundServiceProvider.overrideWithValue(refunds),
          shipmentServiceProvider.overrideWithValue(shipments),
          reviewServiceProvider.overrideWithValue(reviews),
          storeServiceProvider.overrideWithValue(stores),
        ],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await t.pumpAndSettle();
  }

  final threeDaysAgo = DateTime.now().subtract(const Duration(days: 3));
  final tenDaysAgo = DateTime.now().subtract(const Duration(days: 10));

  testWidgets('already reviewed product and store: done labels, no buttons', (
    t,
  ) async {
    when(
      () => reviews.getMyReviewedProductIds(),
    ).thenAnswer((_) async => {111}); // item 11 -> product 111
    when(() => stores.getMyReviewedStoreIds()).thenAnswer((_) async => {4});
    final threeDaysAgo = DateTime.now().subtract(const Duration(days: 3));
    await pump(
      t,
      _master([
        _sub(10, OrderStatus.DELIVERED, [11, 12], deliveredAt: threeDaysAgo),
      ]),
    );

    expect(find.byKey(const Key('review-button-11')), findsNothing);
    expect(find.byKey(const Key('reviewed-11')), findsOneWidget);
    expect(find.byKey(const Key('review-button-12')), findsOneWidget);
    expect(find.byKey(const Key('rate-store-10')), findsNothing);
    expect(find.byKey(const Key('store-rated-10')), findsOneWidget);
    // Refunds are separate from reviews.
    expect(find.byKey(const Key('refund-button-11')), findsOneWidget);
  });

  testWidgets('tapping an item opens its product', (t) async {
    await pump(
      t,
      _master([
        _sub(10, OrderStatus.SHIPPED, [11]),
      ]),
    );

    await t.tap(find.text('Item 11'));
    await t.pumpAndSettle();

    expect(find.text('PRODUCT 111'), findsOneWidget);
  });

  // The seller moves the order on (PAID -> SHIPPED -> DELIVERED) while the
  // buyer is elsewhere: opening the detail again must show the new status,
  // otherwise review / refund never appear.
  test('the detail is fetched again each time it is opened', () async {
    final container = ProviderContainer(
      overrides: [
        ...signedInOverrides(),
        orderServiceProvider.overrideWithValue(orders),
      ],
    );
    addTearDown(container.dispose);
    when(() => orders.getOrder(1)).thenAnswer((_) async => _master([]));

    final first = container.listen(orderDetailProvider(1), (_, _) {});
    await container.read(orderDetailProvider(1).future);
    // Let the session settle (it may refetch once on its own).
    await Future<void>.delayed(const Duration(milliseconds: 50));
    clearInteractions(orders);
    first.close();
    await Future<void>.delayed(Duration.zero);

    final second = container.listen(orderDetailProvider(1), (_, _) {});
    await container.read(orderDetailProvider(1).future);
    second.close();

    verify(() => orders.getOrder(1)).called(1);
  });

  testWidgets('delivered item inside the window: review + refund + store', (
    t,
  ) async {
    await pump(
      t,
      _master([
        _sub(10, OrderStatus.DELIVERED, [11], deliveredAt: threeDaysAgo),
        _sub(20, OrderStatus.SHIPPED, [21], storeId: 5),
      ]),
    );
    expect(find.byKey(const Key('review-button-11')), findsOneWidget);
    expect(find.byKey(const Key('refund-button-11')), findsOneWidget);
    expect(find.byKey(const Key('refund-window-10')), findsOneWidget);
    expect(find.byKey(const Key('rate-store-10')), findsOneWidget);
    // Not delivered: no actions at all.
    expect(find.byKey(const Key('review-button-21')), findsNothing);
    expect(find.byKey(const Key('refund-button-21')), findsNothing);
    expect(find.byKey(const Key('rate-store-20')), findsNothing);
  });

  testWidgets(
    'after the 7 day window the refund button is gone, review stays',
    (t) async {
      await pump(
        t,
        _master([
          _sub(10, OrderStatus.DELIVERED, [11], deliveredAt: tenDaysAgo),
        ]),
      );
      expect(find.byKey(const Key('refund-button-11')), findsNothing);
      expect(find.byKey(const Key('refund-window-10')), findsNothing);
      expect(find.byKey(const Key('review-button-11')), findsOneWidget);
    },
  );

  testWidgets('an item with a request shows its status instead of the button', (
    t,
  ) async {
    when(
      () => refunds.getMyRefunds(
        page: any(named: 'page'),
        size: any(named: 'size'),
      ),
    ).thenAnswer((_) async => _refunds([_refund(12, RefundStatus.PENDING)]));
    await pump(
      t,
      _master([
        _sub(10, OrderStatus.DELIVERED, [11, 12], deliveredAt: threeDaysAgo),
      ]),
    );
    expect(find.byKey(const Key('refund-button-11')), findsOneWidget);
    expect(find.byKey(const Key('refund-button-12')), findsNothing);
    expect(find.byType(RefundStatusBadge), findsOneWidget);
  });

  testWidgets('no store id: no "rate the store" button', (t) async {
    await pump(
      t,
      _master([
        _sub(
          10,
          OrderStatus.DELIVERED,
          [11],
          storeId: null,
          deliveredAt: threeDaysAgo,
        ),
      ]),
    );
    expect(find.byKey(const Key('rate-store-10')), findsNothing);
  });

  testWidgets('review and store buttons open their sheets', (t) async {
    await pump(
      t,
      _master([
        _sub(10, OrderStatus.DELIVERED, [11], deliveredAt: threeDaysAgo),
      ]),
    );
    await t.ensureVisible(find.byKey(const Key('review-button-11')));
    await t.tap(find.byKey(const Key('review-button-11')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('sheet.productReview')), findsOneWidget);
    await t.tapAt(const Offset(10, 10));
    await t.pumpAndSettle();

    await t.ensureVisible(find.byKey(const Key('rate-store-10')));
    await t.tap(find.byKey(const Key('rate-store-10')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('sheet.storeReview')), findsOneWidget);
  });

  testWidgets('requesting a refund refreshes the item to its new status', (
    t,
  ) async {
    await pump(
      t,
      _master([
        _sub(10, OrderStatus.DELIVERED, [11], deliveredAt: threeDaysAgo),
      ]),
    );
    when(
      () => refunds.requestRefund(orderItemId: 11, reason: 'Broken'),
    ).thenAnswer((_) async => _refund(11, RefundStatus.PENDING));
    await t.ensureVisible(find.byKey(const Key('refund-button-11')));
    await t.tap(find.byKey(const Key('refund-button-11')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('sheet.refund')), findsOneWidget);

    when(
      () => refunds.getMyRefunds(
        page: any(named: 'page'),
        size: any(named: 'size'),
      ),
    ).thenAnswer((_) async => _refunds([_refund(11, RefundStatus.PENDING)]));
    await t.enterText(find.byKey(const Key('refund-reason')), 'Broken');
    await t.tap(find.byKey(const Key('refund-submit')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('sheet.refund')), findsNothing);
    expect(find.byKey(const Key('refund-button-11')), findsNothing);
    expect(find.byType(RefundStatusBadge), findsOneWidget);
  });

  group('shipment card', () {
    testWidgets('shows status + tracking number and opens the tracking page', (
      t,
    ) async {
      when(
        () => shipments.getByOrder(20),
      ).thenAnswer((_) async => _shipment('FRK-2', ShipmentStatus.IN_TRANSIT));
      await pump(
        t,
        _master([
          _sub(20, OrderStatus.SHIPPED, [21]),
        ]),
      );
      expect(find.byKey(const Key('shipment-card-20')), findsOneWidget);
      expect(find.text('FRK-2'), findsOneWidget);
      expect(find.text('tracking.status.IN_TRANSIT'), findsOneWidget);
      await t.ensureVisible(find.byKey(const Key('shipment-card-20')));
      await t.tap(find.byKey(const Key('shipment-card-20')));
      await t.pumpAndSettle();
      expect(find.text('TRACK FRK-2'), findsOneWidget);
    });

    testWidgets('not shipped yet is a calm message, not an error', (t) async {
      await pump(
        t,
        _master([
          _sub(20, OrderStatus.PAID, [21]),
        ]),
      );
      expect(find.text('orders.shipment.notShipped'), findsOneWidget);
      expect(find.text('common.retry'), findsNothing);
    });

    testWidgets('a failed lookup offers a retry', (t) async {
      when(() => shipments.getByOrder(20)).thenThrow(Exception('x'));
      await pump(
        t,
        _master([
          _sub(20, OrderStatus.SHIPPED, [21]),
        ]),
      );
      expect(find.byKey(const Key('shipment-retry-20')), findsOneWidget);
      when(
        () => shipments.getByOrder(20),
      ).thenAnswer((_) async => _shipment('FRK-2', ShipmentStatus.IN_TRANSIT));
      await t.tap(find.byKey(const Key('shipment-retry-20')));
      await t.pumpAndSettle();
      expect(find.text('FRK-2'), findsOneWidget);
    });

    testWidgets('PENDING (unpaid) sub-orders show no shipment card', (t) async {
      await pump(
        t,
        _master([
          _sub(20, OrderStatus.PENDING, [21]),
        ]),
      );
      expect(find.byKey(const Key('shipment-card-20')), findsNothing);
      verifyNever(() => shipments.getByOrder(20));
    });
  });

  testWidgets('"review" in the notifications opens the first open review', (
    t,
  ) async {
    when(
      () => reviews.getMyReviewedProductIds(),
    ).thenAnswer((_) async => {111});
    await pump(
      t,
      _master([
        _sub(10, OrderStatus.SHIPPED, [10]),
        _sub(11, OrderStatus.DELIVERED, [11, 12], deliveredAt: DateTime.now()),
      ]),
      openReview: true,
    );
    final sheet = t.widget<ProductReviewSheet>(find.byType(ProductReviewSheet));
    expect(sheet.productId, 112);
  });

  testWidgets('no review form when everything is reviewed', (t) async {
    when(
      () => reviews.getMyReviewedProductIds(),
    ).thenAnswer((_) async => {111});
    await pump(
      t,
      _master([
        _sub(11, OrderStatus.DELIVERED, [11], deliveredAt: DateTime.now()),
      ]),
      openReview: true,
    );
    expect(find.byType(ProductReviewSheet), findsNothing);
  });
}
