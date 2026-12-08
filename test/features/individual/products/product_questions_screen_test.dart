import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/api_response.dart';
import 'package:vendora_mobile/core/models/product.dart';
import 'package:vendora_mobile/core/models/product_question.dart';
import 'package:vendora_mobile/core/services/product_service.dart';
import 'package:vendora_mobile/core/services/question_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/features/individual/products/product_questions_screen.dart';
import 'package:vendora_mobile/features/shared/providers/auth_provider.dart';
import 'package:vendora_mobile/features/shared/widgets/empty_state.dart';
import 'package:vendora_mobile/features/shared/widgets/error_retry_view.dart';
import 'package:vendora_mobile/features/shared/widgets/skeleton.dart';

import '../../../support/signed_in.dart';

class MockQuestionService extends Mock implements QuestionService {}

class MockProductService extends Mock implements ProductService {}

PageableResponse<ProductQuestion> _page(List<ProductQuestion> q) =>
    PageableResponse(
      content: q,
      totalPages: 1,
      totalElements: q.length,
      pageNumber: 0,
    );

const _answered = ProductQuestion(
  id: 1,
  productId: 7,
  questionText: 'Works with iPhone?',
  answerText: 'Yes, Bluetooth 5.3.',
  answered: true,
);
const _pending = ProductQuestion(
  id: 2,
  productId: 7,
  questionText: 'Case included?',
  answered: false,
);

void main() {
  late MockQuestionService service;
  late MockProductService products;

  setUp(() {
    service = MockQuestionService();
    products = MockProductService();
    when(() => products.getProduct(7)).thenAnswer(
      (_) async =>
          Product(id: 7, name: 'Kulaklık', unitPrice: 5, stockQuantity: 1),
    );
  });

  Future<void> pump(WidgetTester t, {bool signedIn = false}) async {
    t.view.physicalSize = const Size(800, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          questionServiceProvider.overrideWithValue(service),
          productServiceProvider.overrideWithValue(products),
          if (signedIn) ...signedInOverrides(),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const ProductQuestionsScreen(productId: 7),
        ),
      ),
    );
    if (signedIn) {
      // The auth provider is lazy: let the stored session load first.
      await ProviderScope.containerOf(
        t.element(find.byType(ProductQuestionsScreen)),
      ).read(authProvider.notifier).initFuture;
    }
  }

  testWidgets('loading shows skeletons', (t) async {
    final done = Completer<PageableResponse<ProductQuestion>>();
    when(
      () => service.getProductQuestions(7, page: 0),
    ).thenAnswer((_) => done.future);
    await pump(t);
    await t.pump();
    expect(find.byType(Skeleton), findsWidgets);
    done.complete(_page([]));
    await t.pumpAndSettle();
  });

  testWidgets('error shows retry', (t) async {
    var calls = 0;
    when(() => service.getProductQuestions(7, page: 0)).thenAnswer((_) async {
      if (++calls == 1) {
        throw DioException(
          requestOptions: RequestOptions(path: '/q'),
          type: DioExceptionType.connectionError,
        );
      }
      return _page([_answered]);
    });
    await pump(t);
    await t.pumpAndSettle();
    expect(find.byType(ErrorRetryView), findsOneWidget);
    await t.tap(find.text('common.retry'));
    await t.pumpAndSettle();
    expect(find.text('Works with iPhone?'), findsOneWidget);
  });

  testWidgets('empty state', (t) async {
    when(
      () => service.getProductQuestions(7, page: 0),
    ).thenAnswer((_) async => _page([]));
    await pump(t);
    await t.pumpAndSettle();
    expect(find.byType(EmptyState), findsOneWidget);
    expect(find.byKey(const Key('questions.ask')), findsOneWidget);
  });

  testWidgets('answered shows the answer, pending shows the waiting note', (
    t,
  ) async {
    when(
      () => service.getProductQuestions(7, page: 0),
    ).thenAnswer((_) async => _page([_answered, _pending]));
    await pump(t);
    await t.pumpAndSettle();
    expect(find.text('Yes, Bluetooth 5.3.'), findsOneWidget);
    expect(find.text('questions.pending'), findsOneWidget);
  });

  testWidgets('guest taps ask: login prompt', (t) async {
    when(
      () => service.getProductQuestions(7, page: 0),
    ).thenAnswer((_) async => _page([_answered]));
    await pump(t);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('questions.ask')));
    await t.pumpAndSettle();
    expect(find.text('auth.loginRequired'), findsOneWidget);
  });

  testWidgets('signed-in user taps ask: sheet opens', (t) async {
    when(
      () => service.getProductQuestions(7, page: 0),
    ).thenAnswer((_) async => _page([_answered]));
    await pump(t, signedIn: true);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('questions.ask')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('sheet.askQuestion')), findsOneWidget);
  });
}
