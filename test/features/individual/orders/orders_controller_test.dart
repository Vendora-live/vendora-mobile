import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/api_response.dart';
import 'package:vendora_mobile/core/models/auth_response.dart';
import 'package:vendora_mobile/core/models/order.dart';
import 'package:vendora_mobile/core/services/auth_service.dart';
import 'package:vendora_mobile/core/services/order_service.dart';
import 'package:vendora_mobile/features/individual/orders/order_detail_controller.dart';
import 'package:vendora_mobile/features/individual/orders/orders_controller.dart';
import 'package:vendora_mobile/features/shared/providers/auth_provider.dart';

import '../../../support/fake_token_storage.dart';

class MockOrderService extends Mock implements OrderService {}

class MockAuthService extends Mock implements AuthService {}

Order _order(int id) =>
    Order(id: id, status: OrderStatus.PAID, grandTotal: 10, createdAt: '');

PageableResponse<Order> _page(
  List<int> ids, {
  int pageNumber = 0,
  int totalPages = 2,
}) => PageableResponse(
  content: ids.map(_order).toList(),
  totalPages: totalPages,
  totalElements: 99,
  pageNumber: pageNumber,
);

class _TestAuth extends AuthNotifier {
  _TestAuth() : super(MockAuthService(), FakeTokenStorage());
  void setUser(int? id) => state = id == null
      ? null
      : UserMeta(userId: id, email: 'a@b.c', role: 'INDIVIDUAL');
}

void main() {
  late MockOrderService service;
  late _TestAuth auth;
  late ProviderContainer container;

  setUp(() {
    service = MockOrderService();
    auth = _TestAuth()..setUser(1);
    container = ProviderContainer(
      overrides: [
        orderServiceProvider.overrideWithValue(service),
        authProvider.overrideWith((ref) => auth),
      ],
    );
    addTearDown(container.dispose);
  });

  group('ordersProvider', () {
    test('loads the first page', () async {
      when(
        () => service.getOrders(page: 0),
      ).thenAnswer((_) async => _page([1, 2]));
      final s = await container.read(ordersProvider.future);
      expect(s.items.map((o) => o.id), [1, 2]);
      expect(s.hasMore, isTrue);
    });

    test('load failure becomes AsyncError, not empty list', () async {
      when(() => service.getOrders(page: 0)).thenThrow(Exception('boom'));
      await expectLater(container.read(ordersProvider.future), throwsException);
      expect(container.read(ordersProvider).hasError, isTrue);
    });

    test('loadMore appends next page and stops at last page', () async {
      when(
        () => service.getOrders(page: 0),
      ).thenAnswer((_) async => _page([1]));
      when(
        () => service.getOrders(page: 1),
      ).thenAnswer((_) async => _page([2], pageNumber: 1));
      await container.read(ordersProvider.future);
      await container.read(ordersProvider.notifier).loadMore();
      final s = container.read(ordersProvider).requireValue;
      expect(s.items.map((o) => o.id), [1, 2]);
      expect(s.hasMore, isFalse);
      await container.read(ordersProvider.notifier).loadMore();
      verify(() => service.getOrders(page: 1)).called(1);
    });

    test(
      'loadMore failure keeps items and records error; retry works',
      () async {
        when(
          () => service.getOrders(page: 0),
        ).thenAnswer((_) async => _page([1]));
        when(() => service.getOrders(page: 1)).thenThrow(Exception('x'));
        await container.read(ordersProvider.future);
        await container.read(ordersProvider.notifier).loadMore();
        var s = container.read(ordersProvider).requireValue;
        expect(s.items.length, 1);
        expect(s.loadMoreError, isNotNull);
        expect(s.isLoadingMore, isFalse);

        when(
          () => service.getOrders(page: 1),
        ).thenAnswer((_) async => _page([2], pageNumber: 1));
        await container.read(ordersProvider.notifier).loadMore();
        s = container.read(ordersProvider).requireValue;
        expect(s.items.length, 2);
        expect(s.loadMoreError, isNull);
      },
    );

    test('refresh reloads from page 0', () async {
      when(
        () => service.getOrders(page: 0),
      ).thenAnswer((_) async => _page([1]));
      await container.read(ordersProvider.future);
      when(
        () => service.getOrders(page: 0),
      ).thenAnswer((_) async => _page([5]));
      await container.read(ordersProvider.notifier).refresh();
      expect(container.read(ordersProvider).requireValue.items.single.id, 5);
    });

    test('user change rebuilds and drops previous user orders', () async {
      when(
        () => service.getOrders(page: 0),
      ).thenAnswer((_) async => _page([1]));
      await container.read(ordersProvider.future);
      when(
        () => service.getOrders(page: 0),
      ).thenAnswer((_) async => _page([9]));
      auth.setUser(2);
      final s = await container.read(ordersProvider.future);
      expect(s.items.single.id, 9);
    });
  });

  group('orderDetailProvider', () {
    test('loads order by id', () async {
      when(() => service.getOrder(7)).thenAnswer((_) async => _order(7));
      final o = await container.read(orderDetailProvider(7).future);
      expect(o.id, 7);
    });

    test('error is AsyncError and invalidate retries', () async {
      when(() => service.getOrder(7)).thenThrow(Exception('x'));
      await expectLater(
        container.read(orderDetailProvider(7).future),
        throwsException,
      );
      when(() => service.getOrder(7)).thenAnswer((_) async => _order(7));
      container.invalidate(orderDetailProvider(7));
      expect((await container.read(orderDetailProvider(7).future)).id, 7);
    });

    test('user change refetches detail', () async {
      when(() => service.getOrder(7)).thenAnswer((_) async => _order(7));
      await container.read(orderDetailProvider(7).future);
      auth.setUser(2);
      await container.read(orderDetailProvider(7).future);
      verify(() => service.getOrder(7)).called(2);
    });
  });
}
