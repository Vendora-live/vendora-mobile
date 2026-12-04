import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/api_response.dart';
import 'package:vendora_mobile/core/models/order.dart';
import 'package:vendora_mobile/core/services/order_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/features/individual/orders/orders_screen.dart';
import 'package:vendora_mobile/features/shared/widgets/pressable.dart';
import 'package:vendora_mobile/features/shared/widgets/staggered_entrance.dart';

class MockOrderService extends Mock implements OrderService {}

Order _o(int id) => Order(
  id: id,
  status: OrderStatus.PAID,
  grandTotal: 10,
  createdAt: '2025-01-02',
);

void main() {
  late MockOrderService service;
  setUp(() {
    service = MockOrderService();
    when(() => service.getOrders(page: 0)).thenAnswer(
      (_) async => PageableResponse(
        content: [_o(1), _o(2)],
        totalPages: 1,
        totalElements: 2,
        pageNumber: 0,
      ),
    );
  });

  Future<void> pump(WidgetTester t, {bool reduced = false}) => t.pumpWidget(
    ProviderScope(
      overrides: [orderServiceProvider.overrideWithValue(service)],
      child: MaterialApp(
        theme: AppTheme.light,
        builder: (context, c) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
          child: c!,
        ),
        home: const OrdersScreen(),
      ),
    ),
  );

  Iterable<double> opacities(WidgetTester t) => t
      .widgetList<Opacity>(
        find.descendant(
          of: find.byType(StaggeredEntrance),
          matching: find.byType(Opacity),
        ),
      )
      .map((o) => o.opacity);

  testWidgets('order cards stagger in once and are Pressable', (t) async {
    await pump(t);
    await t.pump();
    await t.pump(const Duration(milliseconds: 16));
    expect(find.byType(StaggeredEntrance), findsNWidgets(2));
    expect(opacities(t), everyElement(lessThan(1)));
    await t.pumpAndSettle();
    expect(opacities(t), everyElement(1));
    expect(
      find.ancestor(
        of: find.byKey(const Key('order-card-1')),
        matching: find.byType(Pressable),
      ),
      findsOneWidget,
    );
  });

  testWidgets('reduced motion: cards are shown immediately', (t) async {
    await pump(t, reduced: true);
    await t.pump();
    await t.pump();
    expect(opacities(t), everyElement(1));
  });
}
