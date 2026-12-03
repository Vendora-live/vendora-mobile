import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/auth/token_storage.dart';
import 'package:vendora_mobile/core/models/cart.dart';
import 'package:vendora_mobile/core/services/auth_service.dart';
import 'package:vendora_mobile/core/services/cart_service.dart';
import 'package:vendora_mobile/features/individual/cart/cart_screen.dart';
import 'package:vendora_mobile/features/shared/widgets/error_retry_view.dart';

import '../../../support/fake_token_storage.dart';

class MockCartService extends Mock implements CartService {}

class MockAuthService extends Mock implements AuthService {}

Widget _app(MockCartService cart) {
  final tokens = FakeTokenStorage()
    ..meta = {'userId': 1, 'email': 'a@b.c', 'role': 'INDIVIDUAL'};
  return ProviderScope(
    overrides: [
      cartServiceProvider.overrideWithValue(cart),
      authServiceProvider.overrideWithValue(MockAuthService()),
      tokenStorageProvider.overrideWithValue(tokens),
    ],
    child: const MaterialApp(home: CartScreen()),
  );
}

void main() {
  late MockCartService service;
  setUp(() => service = MockCartService());

  testWidgets('shows a progress indicator while loading', (tester) async {
    final gate = Completer<Cart>();
    when(() => service.getCart()).thenAnswer((_) => gate.future);

    await tester.pumpWidget(_app(service));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(ErrorRetryView), findsNothing);
  });

  testWidgets('error shows ErrorRetryView and Retry reloads', (tester) async {
    var calls = 0;
    when(() => service.getCart()).thenAnswer((_) async {
      if (calls++ == 0) {
        throw DioException(
            requestOptions: RequestOptions(path: '/cart'),
            type: DioExceptionType.connectionError);
      }
      return Cart(cartId: 'c', userId: 1, total: 0);
    });

    await tester.pumpWidget(_app(service));
    await tester.pumpAndSettle();
    expect(find.byType(ErrorRetryView), findsOneWidget);
    expect(find.text('cart.empty'), findsNothing,
        reason: 'a failed load is not an empty cart');

    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(find.byType(ErrorRetryView), findsNothing);
    expect(find.text('cart.empty'), findsOneWidget);
  });

  testWidgets('data renders the cart items', (tester) async {
    when(() => service.getCart()).thenAnswer((_) async => Cart(
          cartId: 'c',
          userId: 1,
          total: 10,
          items: [
            CartItem(
                itemId: 1,
                productId: 2,
                productName: 'Mug',
                unitPrice: 10,
                quantity: 1),
          ],
        ));

    await tester.pumpWidget(_app(service));
    await tester.pumpAndSettle();

    expect(find.text('Mug'), findsOneWidget);
  });
}
