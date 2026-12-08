import 'package:alchemist/alchemist.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart'; // ignore: depend_on_referenced_packages
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/api_response.dart';
import 'package:vendora_mobile/core/models/order.dart';
import 'package:vendora_mobile/core/services/order_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/features/individual/orders/order_detail_screen.dart';
import 'package:vendora_mobile/features/individual/orders/orders_screen.dart';

import '../../../support/signed_in.dart';
import '../../../support/goldens.dart';

class MockOrderService extends Mock implements OrderService {}

OrderItem _item(int id, String name, double price, int qty) => OrderItem(
  id: id,
  productId: id,
  productName: name,
  price: price,
  quantity: qty,
);

final _items = [
  _item(1, 'Wireless Headphones', 1299.5, 1),
  _item(2, 'Phone Case', 149, 2),
  _item(3, 'USB-C Cable', 89.9, 3),
  _item(4, 'Charger', 399, 1),
];

Order _order(int id, OrderStatus s, {List<OrderItem>? items}) => Order(
  id: id,
  status: s,
  grandTotal: 1299.5,
  createdAt: '2025-01-02',
  items: items ?? _items,
);

Widget _screen(Widget screen, MockOrderService service, ThemeData theme) =>
    ProviderScope(
      overrides: [
        ...signedInOverrides(),
        orderServiceProvider.overrideWithValue(service),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: theme,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('en'), Locale('tr')],
        home: screen,
      ),
    );

void _golden(
  String name,
  Widget screen,
  void Function(MockOrderService) arrange,
) {
  goldenTest(
    skip: skipGoldens,
    name,
    fileName: name,
    pumpBeforeTest: (t) async {
      await precacheImages(t);
      await t.pumpAndSettle();
    },
    builder: () {
      final service = MockOrderService();
      arrange(service);
      return GoldenTestGroup(
        scenarioConstraints: const BoxConstraints(
          maxWidth: 360,
          maxHeight: 640,
        ),
        children: [
          for (final t in [('light', AppTheme.light), ('dark', AppTheme.dark)])
            GoldenTestScenario(
              name: t.$1,
              child: SizedBox(
                width: 360,
                height: 640,
                child: _screen(screen, service, t.$2),
              ),
            ),
        ],
      );
    },
  );
}

void main() {
  _golden('orders_list', const OrdersScreen(), (s) {
    when(() => s.getOrders(page: 0)).thenAnswer(
      (_) async => PageableResponse(
        content: [
          _order(101, OrderStatus.PENDING),
          _order(102, OrderStatus.SHIPPED, items: _items.take(2).toList()),
          _order(103, OrderStatus.DELIVERED, items: _items.take(1).toList()),
        ],
        totalPages: 1,
        totalElements: 3,
        pageNumber: 0,
      ),
    );
  });

  _golden('order_detail_pending', const OrderDetailScreen(orderId: 101), (s) {
    when(() => s.getOrder(101)).thenAnswer(
      (_) async => Order(
        id: 101,
        status: OrderStatus.PENDING,
        grandTotal: 1299.5,
        createdAt: '2025-01-02',
        items: _items.take(2).toList(),
        subOrders: [
          _order(102, OrderStatus.PENDING, items: _items.take(1).toList()),
        ],
      ),
    );
  });
}
