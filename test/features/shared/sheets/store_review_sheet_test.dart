import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/store.dart';
import 'package:vendora_mobile/core/services/store_service.dart';
import 'package:vendora_mobile/features/shared/sheets/store_review_sheet.dart';

import '../widgets/test_app.dart';

class MockStoreService extends Mock implements StoreService {}

StoreReview ok() => const StoreReview(
  id: 1,
  deliveryRating: 5,
  communicationRating: 4,
  packagingRating: 3,
  averageRating: 4,
);

void main() {
  late MockStoreService service;
  Object? result;

  setUp(() {
    service = MockStoreService();
    result = 'not-closed';
  });

  Future<void> open(WidgetTester t) async {
    await t.pumpWidget(
      ProviderScope(
        overrides: [storeServiceProvider.overrideWithValue(service)],
        child: wrapApp(
          Builder(
            builder: (context) => TextButton(
              onPressed: () async => result = await showStoreReviewSheet(
                context,
                storeId: 2,
                storeName: 'TeknoMarket',
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
  }

  Future<void> rate(WidgetTester t, String row, int n) async {
    final star = find.descendant(
      of: find.byKey(Key('storeReview.$row')),
      matching: find.byKey(Key('starInput.$n')),
    );
    await t.ensureVisible(star);
    await t.tap(star);
    await t.pump();
  }

  FilledButton submit(WidgetTester t) => t.widget<FilledButton>(
    find.descendant(
      of: find.byKey(const Key('storeReview.submit')),
      matching: find.byType(FilledButton),
    ),
  );

  testWidgets('submit stays disabled until all three ratings are set', (
    t,
  ) async {
    await open(t);
    expect(submit(t).onPressed, isNull);
    await rate(t, 'delivery', 5);
    await rate(t, 'communication', 4);
    expect(submit(t).onPressed, isNull);
    await rate(t, 'packaging', 3);
    expect(submit(t).onPressed, isNotNull);
  });

  testWidgets('submits the ratings + comment and closes with true', (t) async {
    when(
      () => service.createReview(
        storeId: any(named: 'storeId'),
        deliveryRating: any(named: 'deliveryRating'),
        communicationRating: any(named: 'communicationRating'),
        packagingRating: any(named: 'packagingRating'),
        commentText: any(named: 'commentText'),
      ),
    ).thenAnswer((_) async => ok());
    await open(t);
    await rate(t, 'delivery', 5);
    await rate(t, 'communication', 4);
    await rate(t, 'packaging', 3);
    await t.enterText(find.byKey(const Key('storeReview.comment')), 'Fast');
    await t.tap(find.byKey(const Key('storeReview.submit')));
    await t.pumpAndSettle();

    verify(
      () => service.createReview(
        storeId: 2,
        deliveryRating: 5,
        communicationRating: 4,
        packagingRating: 3,
        commentText: 'Fast',
      ),
    ).called(1);
    expect(find.byKey(const Key('sheet.storeReview')), findsNothing);
    expect(result, true);
  });

  testWidgets('shows a spinner and blocks resubmits while sending', (t) async {
    final c = Completer<StoreReview>();
    when(
      () => service.createReview(
        storeId: any(named: 'storeId'),
        deliveryRating: any(named: 'deliveryRating'),
        communicationRating: any(named: 'communicationRating'),
        packagingRating: any(named: 'packagingRating'),
        commentText: any(named: 'commentText'),
      ),
    ).thenAnswer((_) => c.future);
    await open(t);
    for (final r in ['delivery', 'communication', 'packaging']) {
      await rate(t, r, 4);
    }
    await t.tap(find.byKey(const Key('storeReview.submit')));
    await t.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(submit(t).onPressed, isNull);
    c.complete(ok());
    await t.pumpAndSettle();
    expect(result, true);
  });

  testWidgets('a backend error shows under the form and keeps the sheet', (
    t,
  ) async {
    when(
      () => service.createReview(
        storeId: any(named: 'storeId'),
        deliveryRating: any(named: 'deliveryRating'),
        communicationRating: any(named: 'communicationRating'),
        packagingRating: any(named: 'packagingRating'),
        commentText: any(named: 'commentText'),
      ),
    ).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/x'),
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: RequestOptions(path: '/x'),
          statusCode: 400,
          data: {
            'exception': {
              'message': 'You have already reviewed this store.',
              'errorKey': 'STORE_ALREADY_REVIEWED',
            },
          },
        ),
      ),
    );
    await open(t);
    for (final r in ['delivery', 'communication', 'packaging']) {
      await rate(t, r, 4);
    }
    await t.tap(find.byKey(const Key('storeReview.submit')));
    await t.pumpAndSettle();
    expect(find.text('You have already reviewed this store.'), findsOneWidget);
    expect(find.byKey(const Key('sheet.storeReview')), findsOneWidget);
    expect(submit(t).onPressed, isNotNull);
    expect(result, 'not-closed');
  });
}
