import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/store.dart';
import 'package:vendora_mobile/core/services/store_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/features/individual/stores/store_detail_screen.dart';
import 'package:vendora_mobile/features/shared/widgets/error_retry_view.dart';
import 'package:vendora_mobile/features/shared/widgets/product_card.dart';
import 'package:vendora_mobile/features/shared/widgets/skeleton.dart';

import 'package:vendora_mobile/features/shared/providers/auth_provider.dart';

import '../../../support/fake_token_storage.dart';
import '../../../support/signed_in.dart';
import '../../../support/social_overrides.dart';
import 'store_fixtures.dart';

void main() {
  late MockStoreService service;

  setUp(() => service = MockStoreService());

  Widget app({bool signedIn = true}) => ProviderScope(
    overrides: [
      storeServiceProvider.overrideWithValue(service),
      // Product tiles carry the favourites heart (task C).
      ...emptySocialOverrides(),
      if (signedIn)
        ...signedInOverrides()
      else
        authProvider.overrideWith(
          (ref) => AuthNotifier(MockAuthService(), FakeTokenStorage()),
        ),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      home: const StoreDetailScreen(storeId: 2),
    ),
  );

  Future<void> pumpTall(WidgetTester t, Widget w) async {
    t.view.physicalSize = const Size(1080, 3200);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(w);
    // The auth notifier restores the session asynchronously.
    await ProviderScope.containerOf(
      t.element(find.byType(StoreDetailScreen)),
    ).read(authProvider.notifier).initFuture;
    await t.pumpAndSettle();
  }

  testWidgets('shows skeletons while the store loads', (t) async {
    stubStoreService(service);
    final c = Completer<Store>();
    when(() => service.getStore(2)).thenAnswer((_) => c.future);
    await t.pumpWidget(app());
    await t.pump();
    expect(find.byType(Skeleton), findsWidgets);
    c.complete(teknoMarket);
    await t.pumpAndSettle();
    expect(find.text('TeknoMarket'), findsWidgets);
  });

  testWidgets('store error shows retry; Retry reloads', (t) async {
    stubStoreService(service);
    var fail = true;
    when(() => service.getStore(2)).thenAnswer((_) async {
      if (fail) throw netErr();
      return teknoMarket;
    });
    await t.pumpWidget(app());
    await t.pumpAndSettle();
    expect(find.byType(ErrorRetryView), findsOneWidget);
    fail = false;
    await t.tap(find.byType(FilledButton));
    await t.pumpAndSettle();
    expect(find.byType(ErrorRetryView), findsNothing);
    expect(find.text('TeknoMarket'), findsWidgets);
  });

  testWidgets('header shows the overall score and three dimension bars', (
    t,
  ) async {
    stubStoreService(service);
    await pumpTall(t, app());
    expect(find.byKey(const Key('store.overall')), findsOneWidget);
    expect(find.text('4.6'), findsWidgets);
    for (final k in ['delivery', 'communication', 'packaging']) {
      expect(find.byKey(Key('store.bar.$k')), findsOneWidget);
    }
    expect(find.text('4.7'), findsOneWidget);
    expect(find.text('4.5'), findsOneWidget);
  });

  testWidgets('a store without reviews shows a note instead of bars', (
    t,
  ) async {
    stubStoreService(service);
    when(() => service.getScore(2)).thenAnswer((_) async => noScore);
    await pumpTall(t, app());
    expect(find.byKey(const Key('store.bar.delivery')), findsNothing);
    expect(find.text('stores.noReviewsYet'), findsOneWidget);
  });

  testWidgets('products tab shows the store products as product cards', (
    t,
  ) async {
    stubStoreService(service);
    await pumpTall(t, app());
    expect(find.byType(ProductCard), findsNWidgets(2));
    expect(find.text('Product 1'), findsOneWidget);
  });

  testWidgets('products tab empty shows a note', (t) async {
    stubStoreService(service, products: const []);
    await pumpTall(t, app());
    expect(find.text('stores.noProducts'), findsOneWidget);
  });

  testWidgets('products error is inline with its own retry', (t) async {
    stubStoreService(service);
    when(
      () => service.getStoreProducts(2, page: any(named: 'page')),
    ).thenThrow(netErr());
    await pumpTall(t, app());
    expect(find.byType(ErrorRetryView), findsOneWidget);
    expect(find.text('TeknoMarket'), findsWidgets); // header still there
  });

  testWidgets('reviews tab lists masked email, comment and sub-ratings', (
    t,
  ) async {
    stubStoreService(service);
    await pumpTall(t, app());
    await t.tap(find.byKey(const Key('store.tab.reviews')));
    await t.pumpAndSettle();
    expect(find.text('f***@gmail.com'), findsOneWidget);
    expect(find.text('Arrived the next day.'), findsOneWidget);
    expect(find.text('a***@outlook.com'), findsOneWidget);
    expect(find.byType(ProductCard), findsNothing);
  });

  testWidgets('reviews tab empty shows a note', (t) async {
    stubStoreService(service, reviews: const []);
    await pumpTall(t, app());
    await t.tap(find.byKey(const Key('store.tab.reviews')));
    await t.pumpAndSettle();
    expect(find.text('stores.noReviewsTitle'), findsOneWidget);
  });

  testWidgets('Write a review opens the sheet; success refreshes data', (
    t,
  ) async {
    stubStoreService(service);
    when(
      () => service.createReview(
        storeId: any(named: 'storeId'),
        deliveryRating: any(named: 'deliveryRating'),
        communicationRating: any(named: 'communicationRating'),
        packagingRating: any(named: 'packagingRating'),
        commentText: any(named: 'commentText'),
      ),
    ).thenAnswer((_) async => storeReview(9));
    await pumpTall(t, app());
    await t.tap(find.byKey(const Key('store.tab.reviews')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('store.writeReview')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('sheet.storeReview')), findsOneWidget);

    for (final row in ['delivery', 'communication', 'packaging']) {
      await t.tap(
        find.descendant(
          of: find.byKey(Key('storeReview.$row')),
          matching: find.byKey(const Key('starInput.5')),
        ),
      );
      await t.pump();
    }
    await t.tap(find.byKey(const Key('storeReview.submit')));
    await t.pumpAndSettle();
    verify(() => service.getScore(2)).called(2);
    verify(() => service.getReviews(2, page: 0)).called(2);
  });

  testWidgets('a guest gets the login prompt instead of the sheet', (t) async {
    stubStoreService(service);
    await pumpTall(t, app(signedIn: false));
    await t.tap(find.byKey(const Key('store.tab.reviews')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('store.writeReview')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('sheet.storeReview')), findsNothing);
    expect(find.text('auth.loginRequired'), findsOneWidget);
  });
}
