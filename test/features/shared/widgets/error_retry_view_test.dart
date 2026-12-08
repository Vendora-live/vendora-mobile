import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/features/shared/widgets/error_retry_view.dart';

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  testWidgets('retry button calls onRetry', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _wrap(ErrorRetryView(error: Exception('x'), onRetry: () => calls++)),
    );
    await tester.tap(find.byType(FilledButton));
    expect(calls, 1);
  });

  testWidgets('never shows raw exception toString', (tester) async {
    await tester.pumpWidget(
      _wrap(
        ErrorRetryView(error: Exception('SECRET_STACK_DETAIL'), onRetry: () {}),
      ),
    );
    expect(find.textContaining('SECRET_STACK_DETAIL'), findsNothing);
    expect(find.textContaining('Exception'), findsNothing);
    expect(find.text('errors.unknown'), findsOneWidget);
  });

  testWidgets('shows translated key for mapped error', (tester) async {
    final err = DioException(
      requestOptions: RequestOptions(path: '/x'),
      type: DioExceptionType.connectionError,
    );
    await tester.pumpWidget(_wrap(ErrorRetryView(error: err, onRetry: () {})));
    expect(find.text('errors.network'), findsOneWidget);
  });

  testWidgets('validation error shows backend message', (tester) async {
    final req = RequestOptions(path: '/x');
    final err = DioException(
      requestOptions: req,
      type: DioExceptionType.badResponse,
      response: Response(
        requestOptions: req,
        statusCode: 400,
        data: {
          'exception': {'message': 'Out of stock'},
        },
      ),
    );
    await tester.pumpWidget(_wrap(ErrorRetryView(error: err, onRetry: () {})));
    expect(find.text('Out of stock'), findsOneWidget);
  });

  testWidgets('retry button meets 48dp touch target', (tester) async {
    await tester.pumpWidget(
      _wrap(ErrorRetryView(error: Exception('x'), onRetry: () {})),
    );
    final size = tester.getSize(find.byType(FilledButton));
    expect(size.height, greaterThanOrEqualTo(48));
  });
}
