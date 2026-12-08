import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/review.dart';
import 'package:vendora_mobile/core/services/review_service.dart';
import 'package:vendora_mobile/features/shared/sheets/product_review_sheet.dart';
import 'package:vendora_mobile/features/shared/widgets/app_button.dart';

import '../widgets/test_app.dart';

class MockReviewService extends Mock implements ReviewService {}

const _review = Review(id: 1, productId: 7, starRating: 4);

DioException _error(String key, String message) => DioException(
  requestOptions: RequestOptions(path: '/api/reviews'),
  type: DioExceptionType.badResponse,
  response: Response(
    requestOptions: RequestOptions(path: '/api/reviews'),
    statusCode: 400,
    data: {
      'exception': {'message': message, 'errorKey': key},
    },
  ),
);

void main() {
  late MockReviewService service;
  Object? result;

  setUp(() {
    service = MockReviewService();
    result = 'not-closed';
  });

  Future<void> open(WidgetTester t) async {
    await t.pumpWidget(
      ProviderScope(
        overrides: [reviewServiceProvider.overrideWithValue(service)],
        child: wrapApp(
          Builder(
            builder: (context) => TextButton(
              onPressed: () async => result = await showProductReviewSheet(
                context,
                productId: 7,
                productName: 'Kulaklık',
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

  AppButton submit(WidgetTester t) =>
      t.widget<AppButton>(find.byKey(const Key('review.submit')));

  testWidgets('shows the product, 5 stars and a disabled submit', (t) async {
    await open(t);
    expect(find.byKey(const Key('sheet.productReview')), findsOneWidget);
    expect(find.text('Kulaklık'), findsOneWidget);
    for (var n = 1; n <= 5; n++) {
      expect(find.byKey(Key('starInput.$n')), findsOneWidget);
    }
    expect(submit(t).onPressed, isNull);
    expect(find.text('reviews.tapToRate'), findsOneWidget);
  });

  testWidgets('tapping star n fills 1..n, shows its label, enables submit', (
    t,
  ) async {
    await open(t);
    await t.tap(find.byKey(const Key('starInput.4')));
    await t.pump();
    expect(find.text('reviews.ratingLabel.4'), findsOneWidget);
    expect(submit(t).onPressed, isNotNull);
    await t.tap(find.byKey(const Key('starInput.2')));
    await t.pump();
    expect(find.text('reviews.ratingLabel.2'), findsOneWidget);
    expect(find.text('reviews.ratingLabel.4'), findsNothing);
  });

  testWidgets('submit sends rating + comment and closes with true', (t) async {
    when(
      () => service.create(
        productId: 7,
        starRating: 4,
        commentText: 'Loud and clear',
      ),
    ).thenAnswer((_) async => _review);
    await open(t);

    await t.tap(find.byKey(const Key('starInput.4')));
    await t.enterText(
      find.byKey(const Key('review.comment')),
      'Loud and clear',
    );
    await t.pump();
    await t.tap(find.byKey(const Key('review.submit')));
    await t.pumpAndSettle();

    verify(
      () => service.create(
        productId: 7,
        starRating: 4,
        commentText: 'Loud and clear',
      ),
    ).called(1);
    expect(result, true);
    expect(find.byKey(const Key('sheet.productReview')), findsNothing);
  });

  testWidgets('comment is optional', (t) async {
    when(
      () => service.create(
        productId: 7,
        starRating: 5,
        commentText: any(named: 'commentText'),
      ),
    ).thenAnswer((_) async => _review);
    await open(t);
    await t.tap(find.byKey(const Key('starInput.5')));
    await t.pump();
    await t.tap(find.byKey(const Key('review.submit')));
    await t.pumpAndSettle();
    expect(result, true);
  });

  testWidgets('loading: the button is busy and the stars are locked', (
    t,
  ) async {
    final done = Completer<Review>();
    when(
      () => service.create(
        productId: 7,
        starRating: 3,
        commentText: any(named: 'commentText'),
      ),
    ).thenAnswer((_) => done.future);
    await open(t);
    await t.tap(find.byKey(const Key('starInput.3')));
    await t.pump();
    await t.tap(find.byKey(const Key('review.submit')));
    await t.pump();

    expect(submit(t).loading, isTrue);
    await t.tap(find.byKey(const Key('starInput.5')));
    await t.pump();
    expect(find.text('reviews.ratingLabel.5'), findsNothing);

    done.complete(_review);
    await t.pumpAndSettle();
    expect(result, true);
  });

  testWidgets('error shows inline, sheet stays open, can retry', (t) async {
    when(
      () => service.create(
        productId: 7,
        starRating: 4,
        commentText: any(named: 'commentText'),
      ),
    ).thenThrow(
      _error('CAN_NOT_REVIEW_THIS_PRODUCT', 'You must receive it first.'),
    );
    await open(t);
    await t.tap(find.byKey(const Key('starInput.4')));
    await t.pump();
    await t.tap(find.byKey(const Key('review.submit')));
    await t.pumpAndSettle();

    expect(find.byKey(const Key('review.error')), findsOneWidget);
    expect(find.text('You must receive it first.'), findsOneWidget);
    expect(find.byKey(const Key('sheet.productReview')), findsOneWidget);
    expect(submit(t).loading, isFalse);
    expect(submit(t).onPressed, isNotNull);
    expect(result, 'not-closed');
  });

  testWidgets('comment shows a live counter', (t) async {
    await open(t);
    expect(find.text('0/1000'), findsOneWidget);
    await t.enterText(find.byKey(const Key('review.comment')), 'abc');
    await t.pump();
    expect(find.text('3/1000'), findsOneWidget);
  });
}
