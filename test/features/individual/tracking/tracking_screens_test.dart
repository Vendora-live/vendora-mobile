import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/shipment.dart';
import 'package:vendora_mobile/core/services/shipment_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/features/individual/tracking/track_package_screen.dart';
import 'package:vendora_mobile/features/individual/tracking/tracking_screen.dart';
import 'package:vendora_mobile/features/shared/widgets/empty_state.dart';
import 'package:vendora_mobile/features/shared/widgets/error_retry_view.dart';
import 'package:vendora_mobile/features/shared/widgets/skeleton.dart';

import '../../shared/widgets/test_app.dart';

class MockShipmentService extends Mock implements ShipmentService {}

Shipment _s(ShipmentStatus status) => Shipment(
  id: 1,
  trackingNumber: 'FRK-1',
  warehouse: 'Istanbul',
  mode: 'STANDARD',
  status: status,
  estimatedDeliveryDate: DateTime(2026, 12, 8),
);

void main() {
  late MockShipmentService service;
  setUp(() => service = MockShipmentService());

  Future<void> pump(WidgetTester t, Widget screen) => t.pumpWidget(
    ProviderScope(
      overrides: [shipmentServiceProvider.overrideWithValue(service)],
      child: wrapApp(screen),
    ),
  );

  group('TrackingScreen', () {
    testWidgets('shows skeletons while loading', (t) async {
      final c = Completer<Shipment?>();
      when(() => service.track('FRK-1')).thenAnswer((_) => c.future);
      await pump(t, const TrackingScreen(trackingNumber: 'FRK-1'));
      expect(find.byType(Skeleton), findsWidgets);
      c.complete(_s(ShipmentStatus.IN_TRANSIT));
      await t.pumpAndSettle();
      expect(find.byType(Skeleton), findsNothing);
    });

    testWidgets('IN_TRANSIT: earlier steps done, current marked, rest todo', (
      t,
    ) async {
      when(
        () => service.track('FRK-1'),
      ).thenAnswer((_) async => _s(ShipmentStatus.IN_TRANSIT));
      await pump(t, const TrackingScreen(trackingNumber: 'FRK-1'));
      await t.pumpAndSettle();
      expect(find.text('FRK-1'), findsOneWidget);
      expect(find.textContaining('Istanbul'), findsOneWidget);
      expect(find.textContaining('STANDARD'), findsOneWidget);
      for (final s in ['PENDING', 'LABEL_CREATED']) {
        expect(find.byKey(Key('track-step-$s-done')), findsOneWidget);
      }
      expect(
        find.byKey(const Key('track-step-IN_TRANSIT-now')),
        findsOneWidget,
      );
      for (final s in ['OUT_FOR_DELIVERY', 'DELIVERED']) {
        expect(find.byKey(Key('track-step-$s-todo')), findsOneWidget);
      }
    });

    testWidgets('DELIVERED: every step done', (t) async {
      when(
        () => service.track('FRK-1'),
      ).thenAnswer((_) async => _s(ShipmentStatus.DELIVERED));
      await pump(t, const TrackingScreen(trackingNumber: 'FRK-1'));
      await t.pumpAndSettle();
      expect(
        find.byKey(const Key('track-step-DELIVERED-done')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('track-step-PENDING-done')), findsOneWidget);
    });

    testWidgets('RETURNED is shown as a terminal state', (t) async {
      when(
        () => service.track('FRK-1'),
      ).thenAnswer((_) async => _s(ShipmentStatus.RETURNED));
      await pump(t, const TrackingScreen(trackingNumber: 'FRK-1'));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('track-step-RETURNED-now')), findsOneWidget);
      expect(find.byKey(const Key('track-step-DELIVERED-todo')), findsNothing);
    });

    testWidgets('unknown number shows the not-found state', (t) async {
      when(() => service.track('NOPE')).thenAnswer((_) async => null);
      await pump(t, const TrackingScreen(trackingNumber: 'NOPE'));
      await t.pumpAndSettle();
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text('tracking.notFound'), findsOneWidget);
    });

    testWidgets('error shows retry and retry refetches', (t) async {
      when(() => service.track('FRK-1')).thenThrow(Exception('SECRET'));
      await pump(t, const TrackingScreen(trackingNumber: 'FRK-1'));
      await t.pumpAndSettle();
      expect(find.byType(ErrorRetryView), findsOneWidget);

      when(
        () => service.track('FRK-1'),
      ).thenAnswer((_) async => _s(ShipmentStatus.PENDING));
      await t.tap(find.byType(FilledButton));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('track-step-PENDING-now')), findsOneWidget);
    });
  });

  group('TrackPackageScreen', () {
    Future<GoRouter> pumpRouter(WidgetTester t) async {
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const TrackPackageScreen()),
          GoRoute(
            path: '/individual/track/:n',
            builder: (_, s) => Text('TRACK ${s.pathParameters['n']}'),
          ),
        ],
      );
      await t.pumpWidget(
        MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      );
      await t.pumpAndSettle();
      return router;
    }

    testWidgets('empty submit shows an error and does not navigate', (t) async {
      await pumpRouter(t);
      await t.tap(find.byKey(const Key('track-submit')));
      await t.pumpAndSettle();
      expect(find.text('tracking.numberRequired'), findsOneWidget);
      expect(find.textContaining('TRACK '), findsNothing);
    });

    testWidgets('submit pushes the tracking route with the trimmed number', (
      t,
    ) async {
      await pumpRouter(t);
      await t.enterText(find.byType(TextField), '  FRK-8A21C9F0 ');
      await t.tap(find.byKey(const Key('track-submit')));
      await t.pumpAndSettle();
      expect(find.text('TRACK FRK-8A21C9F0'), findsOneWidget);
    });
  });
}
