import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vendora_mobile/core/auth/token_storage.dart';
import 'package:vendora_mobile/core/models/auth_response.dart';
import 'package:vendora_mobile/core/push/push_gateway.dart';
import 'package:vendora_mobile/core/router/app_router.dart';
import 'package:vendora_mobile/core/services/auth_service.dart';
import 'package:vendora_mobile/core/services/notification_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/features/shared/notifications/live_updates_host.dart';
import 'package:vendora_mobile/features/shared/notifications/push_host.dart';
import 'package:vendora_mobile/features/shared/notifications/push_switch.dart';
import 'package:vendora_mobile/features/shared/providers/auth_provider.dart';

import '../../../support/fake_push_gateway.dart';
import '../../../support/fake_token_storage.dart';
import '../../../support/signed_in.dart';
import 'notification_support.dart';

Map<String, String> _push(String type, {String userId = '1'}) => {
  'id': '7',
  'userId': userId,
  'type': type,
  'orderId': '871',
};

void main() {
  late FakePushGateway firebase;
  late MockNotificationService service;
  late StreamController<LiveEvent> live;
  late ProviderContainer container;
  late GoRouter router;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    firebase = FakePushGateway();
    service = MockNotificationService();

    stub(service, unread: 1);
    when(() => service.live()).thenAnswer((_) {
      live = StreamController<LiveEvent>(); // a new connection every time
      return live.stream;
    });
    when(() => service.registerPhone(any(), any())).thenAnswer((_) async {});
  });

  Future<void> pump(
    WidgetTester t, {
    bool signedIn = true,
    String role = 'INDIVIDUAL',
  }) async {
    router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: PushSwitch()),
        ),
        GoRoute(
          path: '/login',
          // Goes home right after signing in, like the real one.
          builder: (context, _) => Consumer(
            builder: (context, ref, _) => TextButton(
              onPressed: () async {
                await ref.read(authProvider.notifier).login('a', 'b');
                if (context.mounted) context.go('/');
              },
              child: const Text('LOGIN'),
            ),
          ),
        ),
        for (final path in [
          '/individual/orders/:id',
          '/individual/refunds',
          '/seller/orders',
        ])
          GoRoute(
            path: path,
            builder: (_, s) => Scaffold(body: Text('${s.uri}')),
          ),
      ],
    );
    final overrides = signedInOverrides(role: role);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          overrides.first,
          signedIn
              ? overrides.last
              : tokenStorageProvider.overrideWithValue(FakeTokenStorage()),
          notificationServiceProvider.overrideWithValue(service),
          routerProvider.overrideWithValue(router),
          pushGatewayProvider.overrideWithValue(firebase),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light,
          routerConfig: router,
          builder: (_, child) =>
              PushHost(child: LiveUpdatesHost(child: child!)),
        ),
      ),
    );
    container = ProviderScope.containerOf(t.element(find.byType(PushSwitch)));
    final auth = container.read(authServiceProvider);
    when(() => auth.login(any(), any())).thenAnswer(
      (_) async => AuthResponse.fromJson({
        'accessToken': 'a',
        'refreshToken': 'r',
        'userId': 1,
        'email': 'x@y.z',
        'role': 'INDIVIDUAL',
      }),
    );
    await t.pumpAndSettle();
  }

  Future<void> close(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump();
  }

  for (final (type, page) in [
    ('ORDER_SHIPPED', '/individual/orders/871'),
    ('REFUND_APPROVED', '/individual/refunds'),
    ('NEW_ORDER', '/seller/orders?tab=0'),
  ]) {
    testWidgets('tapping $type opens $page and reads the entry', (t) async {
      await pump(t);
      firebase.tap(_push(type));
      await t.pumpAndSettle();
      expect(find.text(page), findsOneWidget);
      verify(() => service.markRead(7)).called(1);
      await close(t);
    });
  }

  testWidgets('signed out: the page opens after signing in', (t) async {
    await pump(t, signedIn: false);
    firebase.tap(_push('ORDER_SHIPPED'));
    await t.pumpAndSettle();
    await t.tap(find.text('LOGIN'));
    await t.pumpAndSettle();
    expect(find.text('/individual/orders/871'), findsOneWidget);
    router.pop();
    await t.pumpAndSettle();
    expect(find.byType(PushSwitch), findsOneWidget, reason: 'home below it');
    await close(t);
  });

  testWidgets('a push for another user opens nothing', (t) async {
    await pump(t);
    firebase.tap(_push('ORDER_SHIPPED', userId: '99'));
    await t.pumpAndSettle();
    expect(find.byType(PushSwitch), findsOneWidget);
    verifyNever(() => service.markRead(any()));
    await close(t);
  });

  testWidgets('a seller is asked when an order comes in', (t) async {
    await pump(t, role: 'CORPORATE');
    live.add((
      name: 'notification',
      data: noticeJson(1, 'EXTRA_PAYMENT_REFUNDED'),
    ));
    await t.pump();
    expect(firebase.asked, 0);
    live.add((name: 'notification', data: noticeJson(2, 'NEW_ORDER')));
    await t.pumpAndSettle(const Duration(seconds: 1));
    expect(firebase.asked, 1);
    await close(t);
  });

  testWidgets('back in front: a permission given outside is noticed', (
    t,
  ) async {
    await pump(t);
    expect(t.widget<Switch>(find.byType(Switch)).value, isFalse);
    firebase.current = PushPermission.granted;
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      t.binding.handleAppLifecycleStateChanged(s);
    }
    await t.pumpAndSettle();
    expect(t.widget<Switch>(find.byType(Switch)).value, isTrue);
    await close(t);
  });

  testWidgets('the switch: forbidden by Android shows where to allow it', (
    t,
  ) async {
    firebase.answer = false;
    await pump(t);
    await t.tap(find.byType(Switch));
    await t.pumpAndSettle();
    expect(find.text('notifications.push.blocked'), findsOneWidget);
    expect(t.widget<Switch>(find.byType(Switch)).value, isFalse);
    await close(t);
  });
}
