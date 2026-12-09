import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/api_response.dart';
import 'package:vendora_mobile/core/models/product_question.dart';
import 'package:vendora_mobile/core/services/seller_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/features/seller/questions/seller_questions_screen.dart';
import 'package:vendora_mobile/core/theme/seller_theme.dart';
import 'package:vendora_mobile/features/shared/providers/auth_provider.dart';
import 'package:vendora_mobile/features/shared/widgets/empty_state.dart';
import 'package:vendora_mobile/features/shared/widgets/error_retry_view.dart';

import '../../../support/signed_in.dart';

class MockSellerService extends Mock implements SellerService {}

ProductQuestion _q(int id, {String? answer, String? customer, DateTime? at}) =>
    ProductQuestion(
      id: id,
      productId: 9,
      productName: 'Product $id',
      questionText: 'Question $id?',
      answerText: answer,
      answered: answer != null,
      customerName: customer,
      createdAt: at,
    );

PageableResponse<ProductQuestion> _page(List<ProductQuestion> items) =>
    PageableResponse(
      content: items,
      totalPages: 1,
      totalElements: items.length,
      pageNumber: 0,
    );

DioException _serverError() => DioException(
  requestOptions: RequestOptions(path: '/x'),
  type: DioExceptionType.badResponse,
  response: Response(
    requestOptions: RequestOptions(path: '/x'),
    statusCode: 500,
  ),
);

void main() {
  late MockSellerService service;

  setUp(() => service = MockSellerService());

  /// [open] answers `unansweredOnly: true`, [all] answers the full list.
  void stubLists({
    required Future<PageableResponse<ProductQuestion>> Function() open,
    required Future<PageableResponse<ProductQuestion>> Function() all,
  }) {
    when(
      () => service.getStoreQuestions(
        7,
        unansweredOnly: true,
        page: any(named: 'page'),
        size: any(named: 'size'),
      ),
    ).thenAnswer((_) => open());
    when(
      () => service.getStoreQuestions(
        7,
        unansweredOnly: false,
        page: any(named: 'page'),
        size: any(named: 'size'),
      ),
    ).thenAnswer((_) => all());
  }

  Future<void> pump(WidgetTester t, {int initialTab = 0}) async {
    t.view.physicalSize = const Size(800, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final container = ProviderContainer(
      overrides: [
        sellerServiceProvider.overrideWithValue(service),
        ...signedInOverrides(role: 'CORPORATE', storeId: 7),
      ],
    );
    addTearDown(container.dispose);
    await container.read(authProvider.notifier).initFuture;
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: sellerTheme(AppTheme.light),
          home: SellerQuestionsScreen(initialTab: initialTab),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> openAnswer(WidgetTester t, int id) async {
    await t.tap(find.byKey(Key('question-card-$id')));
    await t.pumpAndSettle();
  }

  testWidgets('unanswered tab lists open questions, answered tab the rest', (
    t,
  ) async {
    stubLists(
      open: () async => _page([_q(1), _q(2)]),
      all: () async => _page([_q(1), _q(2), _q(3, answer: 'Yes')]),
    );
    await pump(t);
    expect(find.byKey(const Key('question-card-1')), findsOneWidget);
    expect(find.byKey(const Key('question-card-2')), findsOneWidget);
    expect(find.byKey(const Key('question-card-3')), findsNothing);
    await t.tap(find.text('seller.questions.done'));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('question-card-3')), findsOneWidget);
    expect(find.text('Yes'), findsOneWidget);
    expect(find.byKey(const Key('question-card-1')), findsNothing);
  });

  testWidgets('card shows customer and date when present', (t) async {
    stubLists(
      open: () async =>
          _page([_q(1, customer: 'F*** D***', at: DateTime(2026, 12, 1))]),
      all: () async => _page([]),
    );
    await pump(t);
    expect(find.textContaining('F*** D***'), findsOneWidget);
    expect(find.textContaining('Dec 1, 2026'), findsOneWidget);
  });

  testWidgets('card renders without customer or date', (t) async {
    stubLists(open: () async => _page([_q(1)]), all: () async => _page([]));
    await pump(t);
    expect(find.byKey(const Key('question-card-1')), findsOneWidget);
    expect(find.text('Question 1?'), findsOneWidget);
    expect(find.textContaining('Dec 1, 2026'), findsNothing);
  });

  testWidgets('initialTab 1 opens the answered tab', (t) async {
    stubLists(
      open: () async => _page([_q(1)]),
      all: () async => _page([_q(1), _q(3, answer: 'Yes')]),
    );
    await pump(t, initialTab: 1);
    expect(find.byKey(const Key('question-card-3')), findsOneWidget);
    expect(find.byKey(const Key('question-card-1')), findsNothing);
  });

  testWidgets('network error shows retry which reloads', (t) async {
    var calls = 0;
    stubLists(
      open: () async {
        calls++;
        if (calls == 1) {
          throw DioException(
            requestOptions: RequestOptions(path: '/q'),
            type: DioExceptionType.connectionError,
          );
        }
        return _page([_q(1)]);
      },
      all: () async => _page([_q(1)]),
    );
    await pump(t);
    expect(find.byType(ErrorRetryView), findsOneWidget);
    await t.tap(find.text('common.retry'));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('question-card-1')), findsOneWidget);
  });

  testWidgets('no questions shows a friendly empty state', (t) async {
    stubLists(open: () async => _page([]), all: () async => _page([]));
    await pump(t);
    expect(find.byType(EmptyState), findsOneWidget);
    expect(find.text('seller.questions.empty'), findsOneWidget);
    await t.tap(find.text('seller.questions.done'));
    await t.pumpAndSettle();
    expect(find.text('seller.questions.emptyDone'), findsOneWidget);
  });

  testWidgets('empty answer is rejected inline and nothing is sent', (t) async {
    stubLists(
      open: () async => _page([_q(1)]),
      all: () async => _page([_q(1)]),
    );
    await pump(t);
    await openAnswer(t, 1);
    expect(find.text('Question 1?'), findsWidgets);
    expect(find.text('Product 1'), findsWidgets);
    await t.enterText(find.byKey(const Key('question-answer-field')), '   ');
    await t.tap(find.byKey(const Key('question-answer-send')));
    await t.pumpAndSettle();
    expect(find.text('seller.questions.error'), findsOneWidget);
    verifyNever(
      () => service.answerQuestion(
        questionId: any(named: 'questionId'),
        text: any(named: 'text'),
      ),
    );
  });

  testWidgets('answer moves question to answered', (t) async {
    var answered = false;
    stubLists(
      open: () async => _page(answered ? [] : [_q(1)]),
      all: () async => _page([_q(1, answer: answered ? 'In stock' : null)]),
    );
    when(
      () => service.answerQuestion(questionId: 1, text: 'In stock'),
    ).thenAnswer((_) async {
      answered = true;
      return _q(1, answer: 'In stock');
    });
    await pump(t);
    await openAnswer(t, 1);
    await t.enterText(
      find.byKey(const Key('question-answer-field')),
      ' In stock ',
    );
    await t.tap(find.byKey(const Key('question-answer-send')));
    await t.pumpAndSettle();
    verify(
      () => service.answerQuestion(questionId: 1, text: 'In stock'),
    ).called(1);
    expect(find.byKey(const Key('sheet.answerQuestion')), findsNothing);
    expect(find.text('seller.questions.toastSent'), findsOneWidget);
    expect(find.byKey(const Key('question-card-1')), findsNothing);
    await t.tap(find.text('seller.questions.done'));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('question-card-1')), findsOneWidget);
    expect(find.text('In stock'), findsOneWidget);
  });

  testWidgets('double tap on send sends one request', (t) async {
    stubLists(
      open: () async => _page([_q(1)]),
      all: () async => _page([_q(1)]),
    );
    final done = Completer<ProductQuestion>();
    when(
      () => service.answerQuestion(questionId: 1, text: 'Yes'),
    ).thenAnswer((_) => done.future);
    await pump(t);
    await openAnswer(t, 1);
    await t.enterText(find.byKey(const Key('question-answer-field')), 'Yes');
    final send = find.byKey(const Key('question-answer-send'));
    await t.tap(send);
    await t.pump();
    await t.tap(send, warnIfMissed: false);
    await t.pump();
    verify(() => service.answerQuestion(questionId: 1, text: 'Yes')).called(1);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    done.complete(_q(1, answer: 'Yes'));
    await t.pumpAndSettle();
  });

  testWidgets('backend error keeps the sheet open and the list unchanged', (
    t,
  ) async {
    stubLists(
      open: () async => _page([_q(1)]),
      all: () async => _page([_q(1)]),
    );
    when(
      () => service.answerQuestion(
        questionId: any(named: 'questionId'),
        text: any(named: 'text'),
      ),
    ).thenThrow(_serverError());
    await pump(t);
    await openAnswer(t, 1);
    await t.enterText(find.byKey(const Key('question-answer-field')), 'Yes');
    await t.tap(find.byKey(const Key('question-answer-send')));
    await t.pumpAndSettle();
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.byKey(const Key('sheet.answerQuestion')), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    verify(
      () => service.getStoreQuestions(
        7,
        unansweredOnly: true,
        page: any(named: 'page'),
        size: any(named: 'size'),
      ),
    ).called(1);
  });
}
