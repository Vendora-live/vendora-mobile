import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/order.dart';
import 'package:vendora_mobile/core/models/refund.dart';
import 'package:vendora_mobile/core/services/refund_service.dart';
import 'package:vendora_mobile/features/shared/sheets/refund_sheet.dart';
import 'package:vendora_mobile/features/shared/widgets/price_text.dart';

import '../widgets/test_app.dart';

class MockRefundService extends Mock implements RefundService {}

final _item = OrderItem(
  id: 11,
  productId: 7,
  productName: 'Kulaklik',
  price: 100,
  quantity: 2,
);

RefundRequest _ok() => const RefundRequest(
  id: 1,
  orderItemId: 11,
  productName: 'Kulaklik',
  storeName: 'S',
  reason: 'r',
  status: RefundStatus.PENDING,
  refundAmount: 200,
);

void main() {
  late MockRefundService service;
  Object? result = 'not-closed';

  setUp(() {
    service = MockRefundService();
    result = 'not-closed';
  });

  Future<void> open(WidgetTester t) async {
    await t.pumpWidget(
      ProviderScope(
        overrides: [refundServiceProvider.overrideWithValue(service)],
        child: wrapApp(
          Builder(
            builder: (context) => TextButton(
              onPressed: () async =>
                  result = await showRefundSheet(context, item: _item),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
  }

  testWidgets('shows the item, its refund amount and a 500 char counter', (
    t,
  ) async {
    await open(t);
    expect(find.byKey(const Key('sheet.refund')), findsOneWidget);
    expect(find.text('Kulaklik'), findsOneWidget);
    expect(find.byType(PriceText), findsOneWidget); // 2 x 100
    expect(find.text('0/500'), findsOneWidget);
    await t.enterText(find.byKey(const Key('refund-reason')), 'abc');
    await t.pump();
    expect(find.text('3/500'), findsOneWidget);
  });

  testWidgets('empty reason is rejected inline and nothing is sent', (t) async {
    await open(t);
    await t.tap(find.byKey(const Key('refund-submit')));
    await t.pumpAndSettle();
    expect(find.text('refunds.reasonRequired'), findsOneWidget);
    verifyNever(
      () => service.requestRefund(
        orderItemId: any(named: 'orderItemId'),
        reason: any(named: 'reason'),
      ),
    );
  });

  testWidgets(
    'submit sends orderItemId + reason, shows loading, returns true',
    (t) async {
      final c = Completer<RefundRequest>();
      when(
        () => service.requestRefund(orderItemId: 11, reason: 'Broken strap'),
      ).thenAnswer((_) => c.future);
      await open(t);
      await t.enterText(
        find.byKey(const Key('refund-reason')),
        '  Broken strap ',
      );
      await t.tap(find.byKey(const Key('refund-submit')));
      await t.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      c.complete(_ok());
      await t.pumpAndSettle();
      expect(find.byKey(const Key('sheet.refund')), findsNothing);
      expect(result, isTrue);
    },
  );

  testWidgets('a reason chip prefixes the field; switching chips swaps it', (
    t,
  ) async {
    await open(t);
    await t.tap(find.byKey(const Key('refund-chip-defective')));
    await t.pump();
    TextField field() => t.widget(find.byKey(const Key('refund-reason')));
    expect(field().controller!.text, 'refunds.reasons.defective: ');
    await t.enterText(
      find.byKey(const Key('refund-reason')),
      'refunds.reasons.defective: Strap broke',
    );
    await t.tap(find.byKey(const Key('refund-chip-wrongItem')));
    await t.pump();
    expect(field().controller!.text, 'refunds.reasons.wrongItem: Strap broke');
  });

  testWidgets('a chip alone is a valid reason (trailing colon dropped)', (
    t,
  ) async {
    when(
      () => service.requestRefund(
        orderItemId: 11,
        reason: 'refunds.reasons.wrongItem',
      ),
    ).thenAnswer((_) async => _ok());
    await open(t);
    await t.tap(find.byKey(const Key('refund-chip-wrongItem')));
    await t.pump();
    await t.tap(find.byKey(const Key('refund-submit')));
    await t.pumpAndSettle();
    expect(result, isTrue);
  });

  testWidgets('backend error stays inline and the sheet stays open', (t) async {
    when(
      () => service.requestRefund(
        orderItemId: any(named: 'orderItemId'),
        reason: any(named: 'reason'),
      ),
    ).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/api/refunds'),
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: RequestOptions(path: '/api/refunds'),
          statusCode: 400,
          data: {
            'exception': {
              'message': 'Refund window has expired',
              'errorKey': 'REFUND_WINDOW_EXPIRED',
            },
          },
        ),
      ),
    );
    await open(t);
    await t.enterText(find.byKey(const Key('refund-reason')), 'late');
    await t.tap(find.byKey(const Key('refund-submit')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('sheet.refund')), findsOneWidget);
    expect(find.text('Refund window has expired'), findsOneWidget);
    expect(result, 'not-closed');
  });
}
