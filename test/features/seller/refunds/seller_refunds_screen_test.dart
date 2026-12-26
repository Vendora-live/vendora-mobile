import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/api_response.dart';
import 'package:vendora_mobile/core/models/refund.dart';
import 'package:vendora_mobile/core/services/seller_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/features/seller/refunds/seller_refunds_screen.dart';
import 'package:vendora_mobile/core/theme/seller_theme.dart';
import 'package:vendora_mobile/features/shared/providers/auth_provider.dart';
import 'package:vendora_mobile/features/shared/widgets/empty_state.dart';
import 'package:vendora_mobile/features/shared/widgets/error_retry_view.dart';

import '../../../support/signed_in.dart';

class MockSellerService extends Mock implements SellerService {}

RefundRequest _r(
  int id, {
  RefundStatus status = RefundStatus.PENDING,
  String? rejection,
  String? customer,
  DateTime? at,
}) => RefundRequest(
  id: id,
  orderItemId: id * 10,
  productName: 'Product $id',
  subOrderId: 500 + id,
  storeName: 'Store',
  reason: 'Wrong item $id',
  status: status,
  rejectionReason: rejection,
  refundAmount: 120,
  customerName: customer,
  createdAt: at,
);

PageableResponse<RefundRequest> _page(List<RefundRequest> items) =>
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

DioException _networkError() => DioException(
  requestOptions: RequestOptions(path: '/x'),
  type: DioExceptionType.connectionError,
);

void main() {
  late MockSellerService service;

  setUp(() => service = MockSellerService());

  void stubList(Future<PageableResponse<RefundRequest>> Function() answer) {
    when(
      () => service.getStoreRefunds(
        7,
        page: any(named: 'page'),
        size: any(named: 'size'),
      ),
    ).thenAnswer((_) => answer());
  }

  Future<void> pump(WidgetTester t) async {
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
          home: const SellerRefundsScreen(),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> openDetail(WidgetTester t, int id) async {
    await t.tap(find.byKey(Key('refund-card-$id')));
    await t.pumpAndSettle();
  }

  testWidgets('pending requests come first, decided ones after', (t) async {
    stubList(
      () async => _page([
        _r(1, status: RefundStatus.REJECTED, rejection: 'No'),
        _r(2),
        _r(3),
      ]),
    );
    await pump(t);
    expect(find.text('seller.refunds.pending'), findsOneWidget);
    expect(find.text('seller.refunds.decided'), findsOneWidget);
    final y2 = t.getTopLeft(find.byKey(const Key('refund-card-2'))).dy;
    final y3 = t.getTopLeft(find.byKey(const Key('refund-card-3'))).dy;
    final y1 = t.getTopLeft(find.byKey(const Key('refund-card-1'))).dy;
    expect(y2, lessThan(y3));
    expect(y3, lessThan(y1));
  });

  testWidgets('card and detail show customer and date when present', (t) async {
    stubList(
      () async =>
          _page([_r(1, customer: 'F*** D***', at: DateTime(2026, 12, 1))]),
    );
    await pump(t);
    expect(find.textContaining('F*** D***'), findsOneWidget);
    expect(find.textContaining('Dec 1, 2026'), findsOneWidget);
    await openDetail(t, 1);
    expect(find.text('F*** D***'), findsOneWidget);
    expect(find.text('Dec 1, 2026'), findsOneWidget);
  });

  testWidgets('card and detail render without customer or date', (t) async {
    stubList(() async => _page([_r(1)]));
    await pump(t);
    expect(find.byKey(const Key('refund-card-1')), findsOneWidget);
    expect(find.textContaining('F*** D***'), findsNothing);
    expect(find.textContaining('Dec 1, 2026'), findsNothing);
    await openDetail(t, 1);
    expect(find.byKey(const Key('sheet.refundDetail')), findsOneWidget);
    expect(find.text('seller.common.customer'), findsNothing);
    expect(find.text('seller.common.date'), findsNothing);
  });

  testWidgets('network error shows retry which reloads', (t) async {
    var calls = 0;
    stubList(() async {
      calls++;
      if (calls == 1) throw _networkError();
      return _page([_r(1)]);
    });
    await pump(t);
    expect(find.byType(ErrorRetryView), findsOneWidget);
    await t.tap(find.text('common.retry'));
    await t.pumpAndSettle();
    expect(find.byType(ErrorRetryView), findsNothing);
    expect(find.byKey(const Key('refund-card-1')), findsOneWidget);
  });

  testWidgets('no refunds shows a friendly empty state', (t) async {
    stubList(() async => _page([]));
    await pump(t);
    expect(find.byType(EmptyState), findsOneWidget);
    expect(find.text('seller.refunds.empty'), findsOneWidget);
  });

  testWidgets('reject requires a reason', (t) async {
    stubList(() async => _page([_r(1)]));
    await pump(t);
    await openDetail(t, 1);
    await t.tap(find.byKey(const Key('refund-detail-reject')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('refund-reject-confirm')));
    await t.pumpAndSettle();
    expect(find.text('seller.refunds.rejectError'), findsOneWidget);
    expect(find.byKey(const Key('sheet.refundReject')), findsOneWidget);
    verifyNever(
      () => service.rejectRefund(
        refundId: any(named: 'refundId'),
        storeId: any(named: 'storeId'),
        reason: any(named: 'reason'),
      ),
    );
  });

  testWidgets('reject sends the trimmed reason and moves the item', (t) async {
    var rejected = false;
    stubList(
      () async => _page([
        _r(
          1,
          status: rejected ? RefundStatus.REJECTED : RefundStatus.PENDING,
          rejection: rejected ? 'Out of policy' : null,
        ),
      ]),
    );
    when(
      () => service.rejectRefund(
        refundId: 1,
        storeId: 7,
        reason: 'Out of policy',
      ),
    ).thenAnswer((_) async {
      rejected = true;
      return _r(1, status: RefundStatus.REJECTED);
    });
    await pump(t);
    await openDetail(t, 1);
    await t.tap(find.byKey(const Key('refund-detail-reject')));
    await t.pumpAndSettle();
    await t.enterText(
      find.byKey(const Key('refund-reject-reason')),
      '  Out of policy  ',
    );
    await t.tap(find.byKey(const Key('refund-reject-confirm')));
    await t.pumpAndSettle();
    verify(
      () => service.rejectRefund(
        refundId: 1,
        storeId: 7,
        reason: 'Out of policy',
      ),
    ).called(1);
    expect(find.byKey(const Key('sheet.refundReject')), findsNothing);
    expect(find.text('seller.refunds.toastRejected'), findsOneWidget);
    expect(find.text('seller.refunds.rejected'), findsWidgets);
  });

  testWidgets('approve moves item to decided', (t) async {
    var approved = false;
    stubList(
      () async => _page([
        _r(1, status: approved ? RefundStatus.APPROVED : RefundStatus.PENDING),
        _r(2),
      ]),
    );
    when(() => service.approveRefund(refundId: 1, storeId: 7)).thenAnswer((
      _,
    ) async {
      approved = true;
      return _r(1, status: RefundStatus.APPROVED);
    });
    await pump(t);
    await openDetail(t, 1);
    await t.tap(find.byKey(const Key('refund-detail-approve')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('refund-approve-confirm')));
    await t.pumpAndSettle();
    verify(() => service.approveRefund(refundId: 1, storeId: 7)).called(1);
    expect(find.text('seller.refunds.toastApproved'), findsOneWidget);
    expect(find.text('seller.refunds.decided'), findsOneWidget);
    final decidedY = t.getTopLeft(find.text('seller.refunds.decided')).dy;
    expect(
      t.getTopLeft(find.byKey(const Key('refund-card-1'))).dy,
      greaterThan(decidedY),
    );
    expect(
      t.getTopLeft(find.byKey(const Key('refund-card-2'))).dy,
      lessThan(decidedY),
    );
  });

  testWidgets('a failed refund stays on top and can only be sent again', (
    t,
  ) async {
    stubList(
      () async => _page([
        _r(1, status: RefundStatus.REJECTED),
        _r(2, status: RefundStatus.FAILED),
      ]),
    );
    when(
      () => service.approveRefund(refundId: 2, storeId: 7),
    ).thenAnswer((_) async => _r(2, status: RefundStatus.REFUNDED));
    await pump(t);
    expect(
      t.getTopLeft(find.byKey(const Key('refund-card-2'))).dy,
      lessThan(t.getTopLeft(find.text('seller.refunds.decided')).dy),
    );
    await openDetail(t, 2);
    expect(find.text('seller.refunds.failedNote'), findsOneWidget);
    expect(find.byKey(const Key('refund-detail-reject')), findsNothing);
    expect(find.text('seller.refunds.retry'), findsOneWidget);
    await t.tap(find.byKey(const Key('refund-detail-approve')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('refund-approve-confirm')));
    await t.pumpAndSettle();
    verify(() => service.approveRefund(refundId: 2, storeId: 7)).called(1);
  });

  testWidgets('an approved refund says the money is on its way', (t) async {
    stubList(() async => _page([_r(1, status: RefundStatus.APPROVED)]));
    await pump(t);
    await openDetail(t, 1);
    expect(find.text('seller.refunds.onItsWay'), findsOneWidget);
    expect(find.byKey(const Key('refund-detail-approve')), findsNothing);
  });

  testWidgets('closing the sheet after a refused refund reloads the list', (
    t,
  ) async {
    var status = RefundStatus.PENDING;
    stubList(() async => _page([_r(1, status: status)]));
    when(() => service.approveRefund(refundId: 1, storeId: 7)).thenAnswer((
      _,
    ) async {
      status = RefundStatus.FAILED;
      throw _serverError();
    });
    await pump(t);
    await openDetail(t, 1);
    await t.tap(find.byKey(const Key('refund-detail-approve')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('refund-approve-confirm')));
    await t.pumpAndSettle();
    await t.tap(find.text('seller.common.cancel'));
    await t.pumpAndSettle();
    expect(find.text('seller.refunds.failed'), findsOneWidget);
  });

  testWidgets('double tap on approve sends one request', (t) async {
    stubList(() async => _page([_r(1)]));
    final done = Completer<RefundRequest>();
    when(
      () => service.approveRefund(refundId: 1, storeId: 7),
    ).thenAnswer((_) => done.future);
    await pump(t);
    await openDetail(t, 1);
    await t.tap(find.byKey(const Key('refund-detail-approve')));
    await t.pumpAndSettle();
    final confirm = find.byKey(const Key('refund-approve-confirm'));
    await t.tap(confirm);
    await t.pump();
    await t.tap(confirm, warnIfMissed: false);
    await t.pump();
    verify(() => service.approveRefund(refundId: 1, storeId: 7)).called(1);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    done.complete(_r(1, status: RefundStatus.APPROVED));
    await t.pumpAndSettle();
  });

  testWidgets('backend error on approve keeps the sheet and the list', (
    t,
  ) async {
    stubList(() async => _page([_r(1)]));
    when(
      () => service.approveRefund(refundId: 1, storeId: 7),
    ).thenThrow(_serverError());
    await pump(t);
    await openDetail(t, 1);
    await t.tap(find.byKey(const Key('refund-detail-approve')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('refund-approve-confirm')));
    await t.pumpAndSettle();
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('errors.server'), findsWidgets);
    expect(find.byKey(const Key('sheet.refundApprove')), findsOneWidget);
    // The confirm button is usable again.
    expect(find.byType(CircularProgressIndicator), findsNothing);
    verify(
      () => service.getStoreRefunds(
        7,
        page: any(named: 'page'),
        size: any(named: 'size'),
      ),
    ).called(1);
  });

  testWidgets('decided refunds open a read-only detail without actions', (
    t,
  ) async {
    stubList(
      () async =>
          _page([_r(1, status: RefundStatus.REJECTED, rejection: 'Used item')]),
    );
    await pump(t);
    await openDetail(t, 1);
    expect(find.byKey(const Key('sheet.refundDetail')), findsOneWidget);
    expect(find.byKey(const Key('refund-detail-approve')), findsNothing);
    expect(find.byKey(const Key('refund-detail-reject')), findsNothing);
    expect(find.text('Used item'), findsWidgets);
  });
}
