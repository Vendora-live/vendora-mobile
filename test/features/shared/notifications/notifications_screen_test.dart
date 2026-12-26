import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/app_notification.dart';
import 'package:vendora_mobile/core/services/notification_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/features/shared/notifications/notification_bell.dart';
import 'package:vendora_mobile/features/shared/notifications/notifications_provider.dart';
import 'package:vendora_mobile/features/shared/notifications/notifications_screen.dart';
import 'package:vendora_mobile/features/shared/providers/auth_provider.dart';
import 'package:vendora_mobile/features/shared/widgets/empty_state.dart';
import 'package:vendora_mobile/features/shared/widgets/error_retry_view.dart';

import '../../../support/signed_in.dart';
import 'notification_support.dart';

void main() {
  late MockNotificationService service;

  setUp(() => service = MockNotificationService());

  Future<ProviderContainer> pump(WidgetTester t, Widget home) async {
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => home),
        for (final path in [
          '/individual/orders/:id',
          '/individual/refunds',
          '/individual/products/:id',
          '/individual/notifications',
          '/seller/orders',
        ])
          GoRoute(
            path: path,
            builder: (_, s) => Scaffold(body: Text('${s.uri}')),
          ),
      ],
    );
    final container = ProviderContainer(
      overrides: [
        ...signedInOverrides(),
        notificationServiceProvider.overrideWithValue(service),
      ],
    );
    addTearDown(container.dispose);
    await container.read(authInitProvider.future);
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await t.pumpAndSettle();
    return container;
  }

  testWidgets('opening the list reads nothing; unread ones stand out', (
    t,
  ) async {
    stub(service, items: [notice(2), notice(1, read: true)], unread: 1);
    await pump(t, const NotificationsScreen());
    expect(find.byKey(const Key('notification-2')), findsOneWidget);
    expect(find.byKey(const Key('notification-dot-2')), findsOneWidget);
    expect(find.byKey(const Key('notification-dot-1')), findsNothing);
    final titles = t
        .widgetList<Text>(find.text('notifications.ORDER_SHIPPED.title'))
        .map((w) => w.style!.fontWeight)
        .toList();
    expect(titles, [FontWeight.w800, FontWeight.w400]);
    verifyNever(() => service.markRead(any()));
    verifyNever(() => service.markAllRead());
  });

  for (final (type, target) in [
    (NotificationType.orderShipped, '/individual/orders/871'),
    (NotificationType.orderDelivered, '/individual/orders/871'),
    (NotificationType.refundApproved, '/individual/refunds'),
    (NotificationType.refundRejected, '/individual/refunds'),
    (NotificationType.extraPaymentRefunded, '/individual/orders/871'),
    (NotificationType.favoritePriceDropped, '/individual/products/12'),
    (NotificationType.newOrder, '/seller/orders?tab=0'),
  ]) {
    testWidgets('${type.apiName} opens $target and is read', (t) async {
      stub(service, items: [notice(1, type: type, productId: 12)], unread: 1);
      await pump(t, const NotificationsScreen());
      await t.tap(find.byKey(const Key('notification-1')));
      await t.pumpAndSettle();
      expect(find.text(target), findsOneWidget);
      verify(() => service.markRead(1)).called(1);
    });
  }

  testWidgets('only a delivered order offers "review"', (t) async {
    stub(
      service,
      items: [
        notice(2, type: NotificationType.orderDelivered),
        notice(1),
      ],
    );
    await pump(t, const NotificationsScreen());
    expect(find.text('notifications.review'), findsOneWidget);
    await t.tap(find.byKey(const Key('notification-action-2')));
    await t.pumpAndSettle();
    expect(find.text('/individual/orders/871?review=1'), findsOneWidget);
    verify(() => service.markRead(2)).called(1);
  });

  testWidgets('an unknown type is readable and goes nowhere', (t) async {
    stub(service, items: [notice(1, type: NotificationType.unknown)]);
    await pump(t, const NotificationsScreen());
    await t.tap(find.text('notifications.unknown'));
    await t.pumpAndSettle();
    expect(find.byType(NotificationsScreen), findsOneWidget);
    verify(() => service.markRead(1)).called(1);
  });

  testWidgets('"mark all as read" is offered only while something is unread', (
    t,
  ) async {
    stub(service, items: [notice(1)], unread: 1);
    final container = await pump(t, const NotificationsScreen());
    await container.read(notificationsProvider.notifier).refresh();
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('notifications-read-all')));
    await t.pumpAndSettle();
    verify(() => service.markAllRead()).called(1);
    expect(find.byKey(const Key('notification-dot-1')), findsNothing);
    expect(find.byKey(const Key('notifications-read-all')), findsNothing);
  });

  testWidgets('empty list and error with retry', (t) async {
    stub(service);
    when(() => service.getPage(page: 0)).thenThrow(Exception('offline'));
    await pump(t, const NotificationsScreen());
    expect(find.byType(ErrorRetryView), findsOneWidget);
    stub(service);
    t.widget<ErrorRetryView>(find.byType(ErrorRetryView)).onRetry();
    await t.pumpAndSettle();
    expect(find.byType(EmptyState), findsOneWidget);
  });

  testWidgets('the bell shows the count, at most 9+, and opens the list', (
    t,
  ) async {
    stub(service, unread: 3);
    final container = await pump(
      t,
      const Scaffold(
        body: NotificationBell(location: '/individual/notifications'),
      ),
    );
    verifyNever(() => service.unreadCount());
    final notifier = container.read(notificationsProvider.notifier);
    await notifier.refresh();
    await t.pumpAndSettle();
    expect(find.text('3'), findsOneWidget);
    stub(service, unread: 10);
    await notifier.refresh();
    await t.pumpAndSettle();
    expect(find.text('9+'), findsOneWidget);
    await t.tap(find.byType(NotificationBell));
    await t.pumpAndSettle();
    expect(find.text('/individual/notifications'), findsOneWidget);
  });

  test('every type has a title and a body', () {
    final en = jsonDecode(File('assets/i18n/en.json').readAsStringSync());
    for (final type in NotificationType.values) {
      if (type == NotificationType.unknown) continue;
      final texts = en['notifications'][type.apiName];
      expect(texts?['title'], isNotNull, reason: type.apiName);
      expect(texts?['body'], isNotNull, reason: type.apiName);
    }
  });
}
