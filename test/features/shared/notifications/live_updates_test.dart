import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/api_response.dart';
import 'package:vendora_mobile/core/models/order.dart';
import 'package:vendora_mobile/core/models/refund.dart';
import 'package:vendora_mobile/core/router/app_router.dart';
import 'package:vendora_mobile/core/services/notification_service.dart';
import 'package:vendora_mobile/core/services/order_service.dart';
import 'package:vendora_mobile/core/services/refund_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/features/individual/orders/orders_controller.dart';
import 'package:vendora_mobile/features/individual/refunds/refunds_controller.dart';
import 'package:vendora_mobile/features/shared/notifications/live_updates_host.dart';
import 'package:vendora_mobile/features/shared/notifications/notifications_provider.dart';
import 'package:vendora_mobile/features/shared/providers/auth_provider.dart';

import '../../../support/signed_in.dart';
import 'notification_support.dart';

class _MockOrderService extends Mock implements OrderService {}

class _MockRefundService extends Mock implements RefundService {}

const _connected = (name: 'connected', data: <String, dynamic>{});

LiveEvent _arrived(int id, String type) =>
    (name: 'notification', data: noticeJson(id, type));

void main() {
  late MockNotificationService service;
  late _MockOrderService orders;
  late _MockRefundService refunds;
  late List<StreamController<LiveEvent>> connections;
  late ProviderContainer container;

  setUp(() {
    service = MockNotificationService();
    orders = _MockOrderService();
    refunds = _MockRefundService();
    connections = [];
    stub(service, unread: 1);
    when(() => service.live()).thenAnswer((_) {
      final c = StreamController<LiveEvent>();
      connections.add(c);
      return c.stream;
    });
    when(() => orders.getOrders(page: 0)).thenAnswer(
      (_) async => PageableResponse<Order>(
        content: const [],
        totalPages: 0,
        totalElements: 0,
        pageNumber: 0,
      ),
    );
    when(() => refunds.getMyRefunds(page: 0)).thenAnswer(
      (_) async => PageableResponse<RefundRequest>(
        content: const [],
        totalPages: 0,
        totalElements: 0,
        pageNumber: 0,
      ),
    );
  });

  /// The app with a home page that watches orders and refunds.
  Future<void> pump(WidgetTester t, {bool signedIn = true}) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Consumer(
            builder: (_, ref, _) {
              ref
                ..watch(ordersProvider)
                ..watch(myRefundsProvider);
              return const Scaffold(body: Text('HOME'));
            },
          ),
        ),
        GoRoute(
          path: '/individual/orders/:id',
          builder: (_, s) => Scaffold(body: Text('${s.uri}')),
        ),
      ],
    );
    final overrides = signedInOverrides();
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          ...overrides,
          notificationServiceProvider.overrideWithValue(service),
          orderServiceProvider.overrideWithValue(orders),
          refundServiceProvider.overrideWithValue(refunds),
          routerProvider.overrideWithValue(router),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light,
          routerConfig: router,
          builder: (_, child) => LiveUpdatesHost(child: child!),
        ),
      ),
    );
    container = ProviderScope.containerOf(t.element(find.text('HOME')));
    await t.pump();
    await t.pump();
    clearInteractions(orders);
    clearInteractions(refunds);
  }

  Future<void> close(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump();
  }

  void lifecycle(WidgetTester t, List<AppLifecycleState> states) {
    for (final s in states) {
      t.binding.handleAppLifecycleStateChanged(s);
    }
  }

  const toBackground = [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ];
  const toFront = [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ];

  testWidgets('connects when signed in and reads the counter', (t) async {
    await pump(t);
    expect(connections, hasLength(1));
    connections.last.add(_connected);
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(container.read(notificationsProvider).unread, 1);
    verifyNever(() => orders.getOrders(page: 0));
    await close(t);
  });

  testWidgets('signing out closes the connection for good', (t) async {
    await pump(t);
    container.read(authProvider.notifier).clearSession();
    await t.pump();
    expect(connections.single.hasListener, isFalse);
    await t.pump(const Duration(minutes: 5));
    expect(connections, hasLength(1));
    await close(t);
  });

  testWidgets('a burst refreshes the matching screens once', (t) async {
    await pump(t);
    connections.last
      ..add(_connected)
      ..add(_arrived(1, 'ORDER_SHIPPED'))
      ..add(_arrived(2, 'ORDER_DELIVERED'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await t.pump();
    verify(() => orders.getOrders(page: 0)).called(1);
    verifyNever(() => refunds.getMyRefunds(page: 0));
    await close(t);
  });

  testWidgets('a short bar announces the entry and opens it', (t) async {
    await pump(t);
    connections.last
      ..add(_connected)
      ..add(_arrived(1, 'ORDER_SHIPPED'));
    await t.pumpAndSettle();
    expect(find.text('notifications.ORDER_SHIPPED.title'), findsOneWidget);
    await t.tap(find.text('notifications.open'));
    await t.pumpAndSettle();
    expect(find.text('/individual/orders/871'), findsOneWidget);
    verify(() => service.markRead(1)).called(1);
    await close(t);
  });

  testWidgets('another device read something: asks for the counter', (t) async {
    await pump(t);
    connections.last.add(_connected);
    await t.pump();
    clearInteractions(service);
    connections.last.add((name: 'notifications-read', data: {}));
    await t.pump();
    verify(() => service.unreadCount()).called(1);
    await close(t);
  });

  testWidgets('waits 1, 2, 5, 15, 30, 30 seconds between attempts', (t) async {
    await pump(t);
    for (final seconds in [1, 2, 5, 15, 30, 30]) {
      final attempts = connections.length;
      connections.last.addError(Exception('offline'));
      await t.pump();
      await t.pump(Duration(milliseconds: seconds * 1000 - 1));
      expect(connections, hasLength(attempts), reason: 'after $seconds s');
      await t.pump(const Duration(milliseconds: 1));
      expect(connections, hasLength(attempts + 1), reason: 'after $seconds s');
    }
    await close(t);
  });

  testWidgets('a connection that lasted starts over with 1 s and catches up', (
    t,
  ) async {
    await pump(t);
    connections.last.addError(Exception('offline'));
    await t.pump(const Duration(seconds: 1));
    connections.last.add(_connected);
    await t.pump();
    await t.pump(const Duration(seconds: 30));
    unawaited(connections.last.close());
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(connections, hasLength(3));
    connections.last.add(_connected);
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await t.pump();
    verify(() => orders.getOrders(page: 0)).called(1);
    verify(() => refunds.getMyRefunds(page: 0)).called(1);
    await close(t);
  });

  testWidgets('closes in the background, reconnects in front', (t) async {
    await pump(t);
    lifecycle(t, toBackground);
    expect(connections.single.hasListener, isFalse);
    await t.pump(const Duration(minutes: 5));
    expect(connections, hasLength(1));
    lifecycle(t, toFront);
    expect(connections, hasLength(2));
    await close(t);
  });
}
