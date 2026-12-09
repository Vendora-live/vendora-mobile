import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/api_response.dart';
import 'package:vendora_mobile/core/models/product.dart';
import 'package:vendora_mobile/core/services/seller_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/features/seller/products/seller_products_screen.dart';
import 'package:vendora_mobile/features/shared/providers/auth_provider.dart';
import 'package:vendora_mobile/features/shared/widgets/empty_state.dart';
import 'package:vendora_mobile/features/shared/widgets/error_retry_view.dart';

import '../../../support/signed_in.dart';

class MockSellerService extends Mock implements SellerService {}

Product product(int id, String name, {double price = 10, int stock = 20}) =>
    Product(
      id: id,
      name: name,
      sku: 'SKU-$id',
      unitPrice: price,
      stockQuantity: stock,
    );

PageableResponse<Product> page(List<Product> items) => PageableResponse(
  content: items,
  totalPages: 1,
  totalElements: items.length,
  pageNumber: 0,
);

final _netError = DioException(
  requestOptions: RequestOptions(path: '/x'),
  type: DioExceptionType.connectionError,
);

void main() {
  late MockSellerService service;

  final items = [
    product(1, 'Red Lamp', stock: 3),
    product(2, 'Blue Desk', stock: 0),
    product(3, 'Green Chair', stock: 20),
    product(4, 'Edge Shelf', stock: 5),
    product(5, 'Six Stool', stock: 6),
  ];

  setUp(() {
    service = MockSellerService();
    when(
      () => service.getProducts(7, size: any(named: 'size')),
    ).thenAnswer((_) async => page(items));
  });

  Future<void> pump(WidgetTester t, {bool lowStockOnly = false}) async {
    final container = ProviderContainer(
      overrides: [
        ...signedInOverrides(role: 'CORPORATE', storeId: 7),
        sellerServiceProvider.overrideWithValue(service),
      ],
    );
    addTearDown(container.dispose);
    await container.read(authProvider.notifier).initFuture;
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: SellerProductsScreen(lowStockOnly: lowStockOnly),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  Finder row(int id) => find.byKey(Key('seller-product-$id'));

  Future<void> openEdit(WidgetTester t, int id) async {
    await t.tap(find.byKey(Key('seller-product-edit-$id')));
    await t.pumpAndSettle();
  }

  Future<void> fill(WidgetTester t, {String? price, String? stock}) async {
    if (price != null) {
      await t.enterText(find.byKey(const Key('qe-price')), price);
    }
    if (stock != null) {
      await t.enterText(find.byKey(const Key('qe-stock')), stock);
    }
    await t.pump();
  }

  testWidgets('shows every product with a web-panel note', (t) async {
    await pump(t);
    for (final id in [1, 2, 3, 4, 5]) {
      expect(row(id), findsOneWidget);
    }
    await t.scrollUntilVisible(
      find.text('seller.products.webAdd'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('seller.products.webAdd'), findsOneWidget);
  });

  testWidgets('low stock filter shows only stock <= 5 including 0', (t) async {
    await pump(t, lowStockOnly: true);
    expect(row(1), findsOneWidget);
    expect(row(2), findsOneWidget);
    expect(row(4), findsOneWidget);
    expect(row(3), findsNothing);
    expect(row(5), findsNothing);
  });

  testWidgets('tapping the low stock chip toggles the filter', (t) async {
    await pump(t);
    await t.tap(find.byKey(const Key('seller-low-filter')));
    await t.pumpAndSettle();
    expect(row(3), findsNothing);
    expect(row(2), findsOneWidget);
    await t.tap(find.byKey(const Key('seller-low-filter')));
    await t.pumpAndSettle();
    expect(row(3), findsOneWidget);
  });

  testWidgets('low stock rows show icon and badge text, others do not', (
    t,
  ) async {
    await pump(t);
    expect(
      find.descendant(
        of: row(1),
        matching: find.textContaining('seller.products.lowBadge'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: row(3),
        matching: find.textContaining('seller.products.lowBadge'),
      ),
      findsNothing,
    );
  });

  testWidgets('search filters by name', (t) async {
    await pump(t);
    await t.enterText(find.byKey(const Key('seller-search')), 'lamp');
    await t.pump(const Duration(milliseconds: 500));
    await t.pumpAndSettle();
    expect(row(1), findsOneWidget);
    expect(row(2), findsNothing);
    expect(row(3), findsNothing);
  });

  testWidgets('search also matches sku', (t) async {
    await pump(t);
    await t.enterText(find.byKey(const Key('seller-search')), 'sku-3');
    await t.pump(const Duration(milliseconds: 500));
    await t.pumpAndSettle();
    expect(row(3), findsOneWidget);
    expect(row(1), findsNothing);
  });

  testWidgets('no match shows a friendly empty state', (t) async {
    await pump(t);
    await t.enterText(find.byKey(const Key('seller-search')), 'zzz');
    await t.pump(const Duration(milliseconds: 500));
    await t.pumpAndSettle();
    expect(find.byType(EmptyState), findsOneWidget);
    expect(find.text('seller.products.empty'), findsOneWidget);
  });

  testWidgets('a store without products shows the empty state', (t) async {
    when(
      () => service.getProducts(7, size: any(named: 'size')),
    ).thenAnswer((_) async => page([]));
    await pump(t);
    expect(find.byType(EmptyState), findsOneWidget);
  });

  testWidgets('network error shows retry view and retry reloads', (t) async {
    when(
      () => service.getProducts(7, size: any(named: 'size')),
    ).thenThrow(_netError);
    await pump(t);
    expect(find.byType(ErrorRetryView), findsOneWidget);
    when(
      () => service.getProducts(7, size: any(named: 'size')),
    ).thenAnswer((_) async => page(items));
    await t.tap(find.byType(FilledButton));
    await t.pumpAndSettle();
    expect(find.byType(ErrorRetryView), findsNothing);
    expect(row(1), findsOneWidget);
  });

  group('quick edit', () {
    setUp(() {
      when(
        () => service.updatePriceStock(
          productId: any(named: 'productId'),
          price: any(named: 'price'),
          stock: any(named: 'stock'),
        ),
      ).thenAnswer((_) async => product(1, 'Red Lamp', price: 99.5, stock: 4));
    });

    testWidgets('sheet is prefilled with the current price and stock', (
      t,
    ) async {
      await pump(t);
      await openEdit(t, 1);
      expect(find.byKey(const Key('sheet.quickEdit')), findsOneWidget);
      expect(find.widgetWithText(TextField, '3'), findsOneWidget);
      expect(find.widgetWithText(TextField, '10'), findsOneWidget);
    });

    testWidgets('save sends one request with new price and stock', (t) async {
      final c = Completer<Product>();
      when(
        () => service.updatePriceStock(productId: 1, price: 99.5, stock: 4),
      ).thenAnswer((_) => c.future);
      await pump(t);
      await openEdit(t, 1);
      await fill(t, price: '99,5', stock: '4');
      await t.tap(find.byKey(const Key('qe-save')));
      await t.pump();
      // pending: spinner shown, second tap does nothing
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await t.tap(find.byKey(const Key('qe-save')), warnIfMissed: false);
      await t.pump();
      c.complete(product(1, 'Red Lamp', price: 99.5, stock: 4));
      await t.pumpAndSettle();
      verify(
        () => service.updatePriceStock(productId: 1, price: 99.5, stock: 4),
      ).called(1);
      expect(find.byKey(const Key('sheet.quickEdit')), findsNothing);
      expect(find.text('seller.products.toastSaved'), findsOneWidget);
    });

    testWidgets('price <= 0 shows an inline error and sends nothing', (
      t,
    ) async {
      await pump(t);
      await openEdit(t, 1);
      await fill(t, price: '0');
      await t.tap(find.byKey(const Key('qe-save')));
      await t.pumpAndSettle();
      expect(find.text('seller.products.priceError'), findsOneWidget);
      verifyNever(
        () => service.updatePriceStock(
          productId: any(named: 'productId'),
          price: any(named: 'price'),
          stock: any(named: 'stock'),
        ),
      );
    });

    testWidgets('negative or fractional stock shows an inline error', (
      t,
    ) async {
      await pump(t);
      await openEdit(t, 1);
      for (final bad in ['-1', '1.5', '']) {
        await fill(t, stock: bad);
        await t.tap(find.byKey(const Key('qe-save')));
        await t.pumpAndSettle();
        expect(find.text('seller.products.stockError'), findsOneWidget);
      }
      verifyNever(
        () => service.updatePriceStock(
          productId: any(named: 'productId'),
          price: any(named: 'price'),
          stock: any(named: 'stock'),
        ),
      );
    });

    testWidgets('zero stock is valid', (t) async {
      await pump(t);
      await openEdit(t, 1);
      await fill(t, stock: '0');
      await t.tap(find.byKey(const Key('qe-save')));
      await t.pumpAndSettle();
      verify(
        () => service.updatePriceStock(productId: 1, price: 10, stock: 0),
      ).called(1);
    });

    testWidgets('backend error: snackbar, sheet stays open, list unchanged', (
      t,
    ) async {
      when(
        () => service.updatePriceStock(
          productId: any(named: 'productId'),
          price: any(named: 'price'),
          stock: any(named: 'stock'),
        ),
      ).thenThrow(_netError);
      await pump(t);
      await openEdit(t, 1);
      await fill(t, price: '50', stock: '9');
      await t.tap(find.byKey(const Key('qe-save')));
      await t.pumpAndSettle();
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.byKey(const Key('sheet.quickEdit')), findsOneWidget);
      // the save button is usable again
      expect(find.byType(CircularProgressIndicator), findsNothing);
      // list not refetched
      verify(() => service.getProducts(7, size: any(named: 'size'))).called(1);
    });
  });
}
