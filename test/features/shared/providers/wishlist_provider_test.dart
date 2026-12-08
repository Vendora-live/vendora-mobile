import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/auth/token_storage.dart';
import 'package:vendora_mobile/core/models/wishlist_item.dart';
import 'package:vendora_mobile/core/services/auth_service.dart';
import 'package:vendora_mobile/core/services/wishlist_service.dart';
import 'package:vendora_mobile/features/shared/providers/auth_provider.dart';
import 'package:vendora_mobile/features/shared/providers/wishlist_provider.dart';

import '../../../support/fake_token_storage.dart';

class MockWishlistService extends Mock implements WishlistService {}

class MockAuthService extends Mock implements AuthService {}

DioException _netError() => DioException(
  requestOptions: RequestOptions(path: '/w'),
  type: DioExceptionType.connectionError,
);

DioException _alreadyExists() => DioException(
  requestOptions: RequestOptions(path: '/w'),
  type: DioExceptionType.badResponse,
  response: Response(
    requestOptions: RequestOptions(path: '/w'),
    statusCode: 400,
    data: {
      'exception': {'message': 'dup', 'errorKey': 'WISHLIST_ALREADY_EXISTS'},
    },
  ),
);

WishlistItem _item(int id) =>
    WishlistItem(productId: id, productName: 'P$id', unitPrice: 1);

void main() {
  late MockWishlistService service;
  late MockAuthService authService;
  late FakeTokenStorage tokens;

  ProviderContainer makeContainer() {
    final c = ProviderContainer(
      overrides: [
        wishlistServiceProvider.overrideWithValue(service),
        authServiceProvider.overrideWithValue(authService),
        tokenStorageProvider.overrideWithValue(tokens),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  Future<ProviderContainer> loggedIn() async {
    final c = makeContainer();
    await c.read(authProvider.notifier).initFuture;
    await c.read(wishlistIdsProvider.future);
    return c;
  }

  setUp(() {
    service = MockWishlistService();
    authService = MockAuthService();
    tokens = FakeTokenStorage()
      ..meta = {'userId': 1, 'email': 'a@b.c', 'role': 'INDIVIDUAL'};
    when(() => authService.logout()).thenAnswer((_) async {});
    when(() => service.getMyProductIds()).thenAnswer((_) async => {5});
  });

  test('loads the ids of the signed-in user', () async {
    final c = await loggedIn();
    expect(c.read(wishlistIdsProvider).value, {5});
  });

  test('guest: empty set, no request', () async {
    tokens.meta = null;
    final c = makeContainer();
    await c.read(authProvider.notifier).initFuture;
    expect(await c.read(wishlistIdsProvider.future), isEmpty);
    verifyNever(() => service.getMyProductIds());
  });

  test('toggle on adds the id and calls the service', () async {
    when(() => service.add(9)).thenAnswer((_) async => _item(9));
    final c = await loggedIn();

    await c.read(wishlistIdsProvider.notifier).toggle(9);

    expect(c.read(wishlistIdsProvider).value, {5, 9});
    verify(() => service.add(9)).called(1);
  });

  test('toggle off removes the id and calls the service', () async {
    when(() => service.removeByProduct(5)).thenAnswer((_) async {});
    final c = await loggedIn();

    await c.read(wishlistIdsProvider.notifier).toggle(5);

    expect(c.read(wishlistIdsProvider).value, isEmpty);
    verify(() => service.removeByProduct(5)).called(1);
  });

  test('the id flips before the request finishes (optimistic)', () async {
    final done = Completer<WishlistItem>();
    when(() => service.add(9)).thenAnswer((_) => done.future);
    final c = await loggedIn();

    final f = c.read(wishlistIdsProvider.notifier).toggle(9);
    await Future<void>.delayed(Duration.zero);
    expect(c.read(wishlistIdsProvider).value, {5, 9});

    done.complete(_item(9));
    await f;
    expect(c.read(wishlistIdsProvider).value, {5, 9});
  });

  test('failure rolls back and rethrows', () async {
    when(() => service.add(9)).thenThrow(_netError());
    final c = await loggedIn();

    await expectLater(
      c.read(wishlistIdsProvider.notifier).toggle(9),
      throwsA(isA<DioException>()),
    );

    expect(c.read(wishlistIdsProvider).value, {5});
  });

  test('removal failure rolls back to favourited', () async {
    when(() => service.removeByProduct(5)).thenThrow(_netError());
    final c = await loggedIn();

    await expectLater(
      c.read(wishlistIdsProvider.notifier).toggle(5),
      throwsA(isA<DioException>()),
    );

    expect(c.read(wishlistIdsProvider).value, {5});
  });

  test('WISHLIST_ALREADY_EXISTS counts as success', () async {
    when(() => service.add(9)).thenThrow(_alreadyExists());
    final c = await loggedIn();

    await c.read(wishlistIdsProvider.notifier).toggle(9);

    expect(c.read(wishlistIdsProvider).value, {5, 9});
  });

  test('a second tap on the same product while pending is ignored', () async {
    final done = Completer<WishlistItem>();
    when(() => service.add(9)).thenAnswer((_) => done.future);
    final c = await loggedIn();
    final n = c.read(wishlistIdsProvider.notifier);

    final first = n.toggle(9);
    await n.toggle(9);
    done.complete(_item(9));
    await first;

    verify(() => service.add(9)).called(1);
    verifyNever(() => service.removeByProduct(9));
  });

  test('logout resets the set and a pending result is dropped', () async {
    final done = Completer<WishlistItem>();
    when(() => service.add(9)).thenAnswer((_) => done.future);
    final c = await loggedIn();

    final f = c.read(wishlistIdsProvider.notifier).toggle(9);
    await Future<void>.delayed(Duration.zero);
    await c.read(authProvider.notifier).logout();
    done.complete(_item(9));
    await f;

    expect(await c.read(wishlistIdsProvider.future), isEmpty);
  });
}
