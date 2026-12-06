import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/api_response.dart';
import 'package:vendora_mobile/core/models/auth_response.dart';
import 'package:vendora_mobile/core/models/refund.dart';
import 'package:vendora_mobile/core/services/auth_service.dart';
import 'package:vendora_mobile/core/services/refund_service.dart';
import 'package:vendora_mobile/features/individual/refunds/refunds_controller.dart';
import 'package:vendora_mobile/features/shared/providers/auth_provider.dart';

import '../../../support/fake_token_storage.dart';

class MockRefundService extends Mock implements RefundService {}

class MockAuthService extends Mock implements AuthService {}

RefundRequest _refund(int id, {int? item, RefundStatus? status}) =>
    RefundRequest(
      id: id,
      orderItemId: item ?? id * 10,
      productName: 'P$id',
      storeName: 'S',
      reason: 'r',
      status: status ?? RefundStatus.PENDING,
      refundAmount: 5,
    );

PageableResponse<RefundRequest> _page(
  List<RefundRequest> items, {
  int pageNumber = 0,
  int totalPages = 1,
}) => PageableResponse(
  content: items,
  totalPages: totalPages,
  totalElements: items.length,
  pageNumber: pageNumber,
);

class _TestAuth extends AuthNotifier {
  _TestAuth() : super(MockAuthService(), FakeTokenStorage());
  void setUser(int? id) => state = id == null
      ? null
      : UserMeta(userId: id, email: 'a@b.c', role: 'INDIVIDUAL');
}

void main() {
  late MockRefundService service;
  late _TestAuth auth;
  late ProviderContainer container;

  setUp(() {
    service = MockRefundService();
    auth = _TestAuth()..setUser(1);
    container = ProviderContainer(
      overrides: [
        refundServiceProvider.overrideWithValue(service),
        authProvider.overrideWith((ref) => auth),
      ],
    );
  });
  tearDown(() => container.dispose());

  group('myRefundsProvider', () {
    test('loads the first page', () async {
      when(
        () => service.getMyRefunds(page: 0),
      ).thenAnswer((_) async => _page([_refund(1)], totalPages: 2));
      final s = await container.read(myRefundsProvider.future);
      expect(s.items.map((r) => r.id), [1]);
      expect(s.hasMore, isTrue);
      expect(s.nextPage, 1);
    });

    test(
      'loadMore appends; a failure keeps items and stores the error',
      () async {
        when(
          () => service.getMyRefunds(page: 0),
        ).thenAnswer((_) async => _page([_refund(1)], totalPages: 3));
        await container.read(myRefundsProvider.future);
        when(() => service.getMyRefunds(page: 1)).thenThrow(Exception('boom'));
        await container.read(myRefundsProvider.notifier).loadMore();
        var s = container.read(myRefundsProvider).requireValue;
        expect(s.items, hasLength(1));
        expect(s.loadMoreError, isNotNull);

        when(() => service.getMyRefunds(page: 1)).thenAnswer(
          (_) async => _page([_refund(2)], pageNumber: 1, totalPages: 3),
        );
        await container.read(myRefundsProvider.notifier).loadMore();
        s = container.read(myRefundsProvider).requireValue;
        expect(s.items.map((r) => r.id), [1, 2]);
        expect(s.loadMoreError, isNull);
        expect(s.hasMore, isTrue);
      },
    );

    test('rebuilds for another user', () async {
      when(
        () => service.getMyRefunds(page: 0),
      ).thenAnswer((_) async => _page([_refund(1)]));
      await container.read(myRefundsProvider.future);
      when(
        () => service.getMyRefunds(page: 0),
      ).thenAnswer((_) async => _page([_refund(9)]));
      auth.setUser(2);
      final s = await container.read(myRefundsProvider.future);
      expect(s.items.single.id, 9);
    });
  });

  group('refundByItemProvider', () {
    test('maps requests by orderItemId across every page', () async {
      when(
        () => service.getMyRefunds(page: 0, size: any(named: 'size')),
      ).thenAnswer((_) async => _page([_refund(1, item: 11)], totalPages: 2));
      when(
        () => service.getMyRefunds(page: 1, size: any(named: 'size')),
      ).thenAnswer(
        (_) async => _page(
          [_refund(2, item: 22, status: RefundStatus.REFUNDED)],
          pageNumber: 1,
          totalPages: 2,
        ),
      );
      final map = await container.read(refundByItemProvider.future);
      expect(map.keys, {11, 22});
      expect(map[22]!.status, RefundStatus.REFUNDED);
    });
  });
}
