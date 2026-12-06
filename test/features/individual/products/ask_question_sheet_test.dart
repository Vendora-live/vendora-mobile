import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/product_question.dart';
import 'package:vendora_mobile/core/services/question_service.dart';
import 'package:vendora_mobile/features/individual/products/ask_question_sheet.dart';
import 'package:vendora_mobile/features/shared/widgets/app_button.dart';

import '../../shared/widgets/test_app.dart';

class MockQuestionService extends Mock implements QuestionService {}

const _q = ProductQuestion(
  id: 1,
  productId: 7,
  questionText: 'q',
  answered: false,
);

void main() {
  late MockQuestionService service;
  Object? result;

  setUp(() {
    service = MockQuestionService();
    result = 'not-closed';
  });

  Future<void> open(WidgetTester t) async {
    await t.pumpWidget(
      ProviderScope(
        overrides: [questionServiceProvider.overrideWithValue(service)],
        child: wrapApp(
          Builder(
            builder: (context) => TextButton(
              onPressed: () async => result = await showAskQuestionSheet(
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
      t.widget<AppButton>(find.byKey(const Key('question.submit')));

  testWidgets('opens with the product and a disabled submit', (t) async {
    await open(t);
    expect(find.byKey(const Key('sheet.askQuestion')), findsOneWidget);
    expect(find.text('Kulaklık'), findsOneWidget);
    expect(submit(t).onPressed, isNull);
    expect(find.text('0/500'), findsOneWidget);
  });

  testWidgets('blank text keeps submit disabled', (t) async {
    await open(t);
    await t.enterText(find.byKey(const Key('question.text')), '   ');
    await t.pump();
    expect(submit(t).onPressed, isNull);
  });

  testWidgets('text is capped at 500 characters', (t) async {
    await open(t);
    await t.enterText(find.byKey(const Key('question.text')), 'a' * 600);
    await t.pump();
    expect(find.text('500/500'), findsOneWidget);
  });

  testWidgets('submit asks the question and closes with true', (t) async {
    when(
      () => service.ask(productId: 7, questionText: 'Case included?'),
    ).thenAnswer((_) async => _q);
    await open(t);
    await t.enterText(find.byKey(const Key('question.text')), 'Case included?');
    await t.pump();
    await t.tap(find.byKey(const Key('question.submit')));
    await t.pumpAndSettle();

    verify(
      () => service.ask(productId: 7, questionText: 'Case included?'),
    ).called(1);
    expect(result, true);
  });

  testWidgets('loading disables the button', (t) async {
    final done = Completer<ProductQuestion>();
    when(
      () => service.ask(productId: 7, questionText: 'hi'),
    ).thenAnswer((_) => done.future);
    await open(t);
    await t.enterText(find.byKey(const Key('question.text')), 'hi');
    await t.pump();
    await t.tap(find.byKey(const Key('question.submit')));
    await t.pump();
    expect(submit(t).loading, isTrue);
    done.complete(_q);
    await t.pumpAndSettle();
  });

  testWidgets('error shows inline and the sheet stays open', (t) async {
    when(() => service.ask(productId: 7, questionText: 'hi')).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/q'),
        type: DioExceptionType.connectionError,
      ),
    );
    await open(t);
    await t.enterText(find.byKey(const Key('question.text')), 'hi');
    await t.pump();
    await t.tap(find.byKey(const Key('question.submit')));
    await t.pumpAndSettle();

    expect(find.byKey(const Key('question.error')), findsOneWidget);
    expect(find.byKey(const Key('sheet.askQuestion')), findsOneWidget);
    expect(submit(t).loading, isFalse);
    expect(result, 'not-closed');
  });
}
