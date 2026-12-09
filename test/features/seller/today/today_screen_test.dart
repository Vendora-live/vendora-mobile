import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/store.dart';
import 'package:vendora_mobile/core/models/store_summary.dart';
import 'package:vendora_mobile/core/services/seller_service.dart';
import 'package:vendora_mobile/core/services/store_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/core/theme/seller_theme.dart';
import 'package:vendora_mobile/features/seller/today/today_screen.dart';
import 'package:vendora_mobile/features/shared/providers/auth_provider.dart';
import 'package:vendora_mobile/features/shared/widgets/error_retry_view.dart';

import '../../../support/signed_in.dart';

class MockSellerService extends Mock implements SellerService {}

class MockStoreService extends Mock implements StoreService {}

const _summary = StoreSummary(
  toShip: 4,
  pendingRefunds: 2,
  unansweredQuestions: 3,
  lowStock: 5,
  todaySales: 4250,
);

final _netError = DioException(
  requestOptions: RequestOptions(path: '/x'),
  type: DioExceptionType.connectionError,
);

void main() {
  late MockSellerService seller;
  late MockStoreService stores;

  setUp(() {
    seller = MockSellerService();
    stores = MockStoreService();
    when(() => seller.getSummary(7)).thenAnswer((_) async => _summary);
    when(
      () => stores.getStore(7),
    ).thenAnswer((_) async => const Store(id: 7, name: 'Acme Home'));
    when(
      () => stores.getScore(7),
    ).thenAnswer((_) async => const StoreScore(overall: 4.6, totalReviews: 31));
  });

  /// Pumps the screen inside a router that records every route it opens.
  Future<List<String>> pump(WidgetTester t) async {
    final visited = <String>[];
    Widget stub(GoRouterState s) {
      visited.add(s.uri.toString());
      return const Scaffold(body: Text('stub'));
    }

    final router = GoRouter(
      initialLocation: '/seller/today',
      routes: [
        GoRoute(
          path: '/seller/today',
          builder: (_, _) => Theme(
            data: sellerTheme(AppTheme.light),
            child: const Scaffold(body: TodayScreen()),
          ),
        ),
        for (final p in [
          '/seller/orders',
          '/seller/products',
          '/seller/refunds',
          '/seller/questions',
          '/seller/reviews',
        ])
          GoRoute(path: p, builder: (_, s) => stub(s)),
      ],
    );
    addTearDown(router.dispose);
    final container = ProviderContainer(
      overrides: [
        ...signedInOverrides(role: 'CORPORATE', storeId: 7),
        sellerServiceProvider.overrideWithValue(seller),
        storeServiceProvider.overrideWithValue(stores),
      ],
    );
    addTearDown(container.dispose);
    await container.read(authProvider.notifier).initFuture;
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await t.pumpAndSettle();
    return visited;
  }

  Finder card(String k) => find.byKey(Key('today-card-$k'));

  testWidgets('shows counts from the summary', (t) async {
    await pump(t);
    expect(find.text('Acme Home'), findsOneWidget);
    for (final e in {
      'ship': '4',
      'refund': '2',
      'question': '3',
      'low': '5',
    }.entries) {
      expect(
        find.descendant(
          of: find.byKey(Key('today-count-${e.key}')),
          matching: find.text(e.value),
        ),
        findsOneWidget,
        reason: e.key,
      );
    }
    expect(find.textContaining('4,250'), findsOneWidget);
    expect(find.textContaining('4.6'), findsOneWidget);
  });

  testWidgets('zero count shows the calm state', (t) async {
    when(() => seller.getSummary(7)).thenAnswer(
      (_) async => const StoreSummary(
        toShip: 0,
        pendingRefunds: 2,
        unansweredQuestions: 0,
        lowStock: 0,
        todaySales: 0,
      ),
    );
    await pump(t);
    expect(find.byKey(const Key('today-count-ship')), findsNothing);
    expect(find.byKey(const Key('today-calm-ship')), findsOneWidget);
    expect(find.byKey(const Key('today-calm-low')), findsOneWidget);
    expect(find.byKey(const Key('today-count-refund')), findsOneWidget);
    expect(find.byKey(const Key('today-calm-refund')), findsNothing);
  });

  testWidgets('tapping each card goes to the right route', (t) async {
    final expected = {
      'ship': '/seller/orders?tab=0',
      'refund': '/seller/refunds',
      'question': '/seller/questions?tab=0',
      'low': '/seller/products?filter=low',
      'review': '/seller/reviews',
      'score': '/seller/reviews?tab=1',
    };
    t.view.physicalSize = const Size(800, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    for (final e in expected.entries) {
      final visited = await pump(t);
      final target = e.key == 'score'
          ? find.byKey(const Key('today-score'))
          : card(e.key);
      await t.ensureVisible(target);
      await t.pumpAndSettle();
      await t.tap(target);
      await t.pumpAndSettle();
      expect(visited, [e.value], reason: e.key);
      // Dispose the tree so autoDispose providers drop before the next pump.
      await t.pumpWidget(const SizedBox());
      await t.pumpAndSettle();
    }
  });

  testWidgets('summary error shows retry and retry reloads', (t) async {
    var calls = 0;
    when(() => seller.getSummary(7)).thenAnswer((_) async {
      calls++;
      if (calls == 1) throw _netError;
      return _summary;
    });
    await pump(t);
    expect(find.byType(ErrorRetryView), findsOneWidget);
    await t.tap(find.byType(FilledButton));
    await t.pumpAndSettle();
    expect(find.byType(ErrorRetryView), findsNothing);
    expect(calls, 2);
    expect(find.byKey(const Key('today-count-ship')), findsOneWidget);
  });

  testWidgets('score error still shows the cards', (t) async {
    when(() => stores.getScore(7)).thenAnswer((_) async => throw _netError);
    when(() => stores.getStore(7)).thenAnswer((_) async => throw _netError);
    await pump(t);
    expect(find.byType(ErrorRetryView), findsNothing);
    expect(find.byKey(const Key('today-count-ship')), findsOneWidget);
    expect(find.byKey(const Key('today-score')), findsNothing);
  });
}
