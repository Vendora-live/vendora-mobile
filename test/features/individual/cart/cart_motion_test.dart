import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/auth/token_storage.dart';
import 'package:vendora_mobile/core/models/cart.dart';
import 'package:vendora_mobile/core/services/auth_service.dart';
import 'package:vendora_mobile/core/services/cart_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/features/individual/cart/cart_screen.dart';
import 'package:vendora_mobile/features/shared/widgets/bottom_action_bar.dart';
import 'package:vendora_mobile/features/shared/widgets/price_text.dart';
import 'package:vendora_mobile/features/shared/widgets/staggered_entrance.dart';

import '../../../support/fake_token_storage.dart';

class MockCartService extends Mock implements CartService {}

class MockAuthService extends Mock implements AuthService {}

Cart _cart() => Cart(
  cartId: 'c',
  userId: 1,
  total: 30,
  items: [
    CartItem(
      itemId: 1,
      productId: 2,
      productName: 'Mug',
      unitPrice: 10,
      quantity: 2,
    ),
    CartItem(
      itemId: 3,
      productId: 4,
      productName: 'Pen',
      unitPrice: 5,
      quantity: 2,
    ),
  ],
);

void main() {
  late MockCartService service;
  setUp(() => service = MockCartService());

  Widget app({bool reduced = false}) => ProviderScope(
    overrides: [
      cartServiceProvider.overrideWithValue(service),
      authServiceProvider.overrideWithValue(MockAuthService()),
      tokenStorageProvider.overrideWithValue(
        FakeTokenStorage()
          ..meta = {'userId': 1, 'email': 'a@b.c', 'role': 'INDIVIDUAL'},
      ),
    ],
    child: MaterialApp.router(
      theme: AppTheme.light,
      builder: (context, c) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
        child: c!,
      ),
      routerConfig: GoRouter(
        routes: [GoRoute(path: '/', builder: (_, _) => const CartScreen())],
      ),
    ),
  );

  Iterable<double> opacities(WidgetTester t) => t
      .widgetList<Opacity>(
        find.descendant(
          of: find.byType(StaggeredEntrance),
          matching: find.byType(Opacity),
        ),
      )
      .map((o) => o.opacity);

  testWidgets('cart rows enter with a stagger, once', (t) async {
    when(() => service.getCart()).thenAnswer((_) async => _cart());
    await t.pumpWidget(app());
    await t.pump();
    await t.pump(const Duration(milliseconds: 16));
    expect(find.byType(StaggeredEntrance), findsNWidgets(2));
    expect(opacities(t), everyElement(lessThan(1)));
    await t.pumpAndSettle();
    expect(opacities(t), everyElement(1));
  });

  testWidgets('reduced motion: rows are shown immediately', (t) async {
    when(() => service.getCart()).thenAnswer((_) async => _cart());
    await t.pumpWidget(app(reduced: true));
    await t.pump();
    await t.pump();
    expect(opacities(t), everyElement(1));
  });

  testWidgets('the total in the bar animates on change', (t) async {
    when(() => service.getCart()).thenAnswer((_) async => _cart());
    await t.pumpWidget(app());
    await t.pumpAndSettle();
    final price = find.descendant(
      of: find.byType(BottomActionBar),
      matching: find.byType(PriceText),
    );
    expect(t.widget<PriceText>(price).animate, isTrue);
  });

  testWidgets('clearing the cart confirms with a snackbar', (t) async {
    when(() => service.getCart()).thenAnswer((_) async => _cart());
    when(() => service.clearCart()).thenAnswer((_) async {});
    await t.pumpWidget(app());
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('cart.clear')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('cart.clear.confirm')));
    await t.pumpAndSettle();
    expect(find.text('cart.cleared'), findsOneWidget);
  });
}
