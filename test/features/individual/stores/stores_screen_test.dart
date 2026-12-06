import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/api_response.dart';
import 'package:vendora_mobile/core/models/store.dart';
import 'package:vendora_mobile/core/services/store_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/features/individual/stores/stores_screen.dart';
import 'package:vendora_mobile/features/shared/widgets/empty_state.dart';
import 'package:vendora_mobile/features/shared/widgets/error_retry_view.dart';
import 'package:vendora_mobile/features/shared/widgets/skeleton.dart';
import 'package:vendora_mobile/features/shared/widgets/star_rating.dart';

import 'store_fixtures.dart';

void main() {
  late MockStoreService service;

  setUp(() => service = MockStoreService());

  Widget app() => ProviderScope(
    overrides: [storeServiceProvider.overrideWithValue(service)],
    child: MaterialApp.router(
      theme: AppTheme.light,
      routerConfig: GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const StoresScreen()),
          GoRoute(
            path: '/individual/stores/:id',
            builder: (_, s) => Text('DETAIL ${s.pathParameters['id']}'),
          ),
        ],
      ),
    ),
  );

  testWidgets('shows skeletons while loading', (t) async {
    final c = Completer<PageableResponse<Store>>();
    when(
      () => service.getStores(page: any(named: 'page')),
    ).thenAnswer((_) => c.future);
    await t.pumpWidget(app());
    await t.pump();
    expect(find.byType(Skeleton), findsWidgets);
  });

  testWidgets('error shows retry; Retry reloads', (t) async {
    var fail = true;
    stubStoreService(service);
    when(() => service.getStores(page: any(named: 'page'))).thenAnswer((
      _,
    ) async {
      if (fail) throw netErr();
      return pageOf([teknoMarket]);
    });
    await t.pumpWidget(app());
    await t.pumpAndSettle();
    expect(find.byType(ErrorRetryView), findsOneWidget);
    fail = false;
    await t.tap(find.byType(FilledButton));
    await t.pumpAndSettle();
    expect(find.text('TeknoMarket'), findsOneWidget);
  });

  testWidgets('empty list shows the empty state', (t) async {
    stubStoreService(service, stores: const []);
    await t.pumpWidget(app());
    await t.pumpAndSettle();
    expect(find.byType(EmptyState), findsOneWidget);
  });

  testWidgets('lists stores with their rating, or a no-reviews note', (
    t,
  ) async {
    stubStoreService(service);
    await t.pumpWidget(app());
    await t.pumpAndSettle();
    expect(find.text('TeknoMarket'), findsOneWidget);
    expect(find.text('Moda Atölyesi'), findsOneWidget);
    // TeknoMarket has a score: compact star + 4.6; Moda has none.
    expect(find.byType(StarRating), findsOneWidget);
    expect(find.text('4.6'), findsOneWidget);
    expect(find.text('stores.noReviewsYet'), findsOneWidget);
  });

  testWidgets('a failing score request just hides the rating', (t) async {
    stubStoreService(service);
    when(() => service.getScore(2)).thenThrow(netErr());
    await t.pumpWidget(app());
    await t.pumpAndSettle();
    expect(find.text('TeknoMarket'), findsOneWidget);
    expect(find.byType(StarRating), findsNothing);
  });

  testWidgets('tapping a store opens its detail route', (t) async {
    stubStoreService(service);
    await t.pumpWidget(app());
    await t.pumpAndSettle();
    await t.tap(find.text('TeknoMarket'));
    await t.pumpAndSettle();
    expect(find.text('DETAIL 2'), findsOneWidget);
  });

  testWidgets('scrolling to the end loads the next page', (t) async {
    when(() => service.getStores(page: 0)).thenAnswer(
      (_) async => pageOf([
        for (var i = 1; i <= 12; i++) Store(id: 100 + i, name: 'Store $i'),
      ], pages: 2),
    );
    when(() => service.getStores(page: 1)).thenAnswer(
      (_) async => pageOf([const Store(id: 200, name: 'Last store')]),
    );
    when(() => service.getScore(any())).thenAnswer((_) async => noScore);
    await t.pumpWidget(app());
    await t.pumpAndSettle();
    await t.drag(find.byType(ListView), const Offset(0, -3000));
    await t.pumpAndSettle();
    verify(() => service.getStores(page: 1)).called(1);
    expect(find.text('Last store'), findsOneWidget);
  });
}
