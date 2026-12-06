import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/api_response.dart';
import 'package:vendora_mobile/core/models/category.dart';
import 'package:vendora_mobile/core/models/product.dart';
import 'package:vendora_mobile/core/services/auth_service.dart';
import 'package:vendora_mobile/core/services/product_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/features/individual/products/product_detail_screen.dart';
import 'package:vendora_mobile/features/individual/products/products_screen.dart';
import 'package:vendora_mobile/features/shared/providers/auth_provider.dart';
import 'package:vendora_mobile/features/shared/widgets/empty_state.dart';
import 'package:vendora_mobile/features/shared/widgets/error_retry_view.dart';
import 'package:vendora_mobile/features/shared/widgets/skeleton.dart';

import '../../../support/fake_token_storage.dart';
import '../../../support/social_overrides.dart';

class MockProductService extends Mock implements ProductService {}

class MockAuthService extends Mock implements AuthService {}

Product p(int id) =>
    Product(id: id, name: 'Name$id', unitPrice: 5, stockQuantity: 3);

DioException netErr() => DioException(
  requestOptions: RequestOptions(path: '/x'),
  type: DioExceptionType.connectionError,
);

void main() {
  late MockProductService service;

  setUp(() {
    service = MockProductService();
    when(() => service.getCategories()).thenAnswer((_) async => <Category>[]);
  });

  Widget app(Widget child) => ProviderScope(
    overrides: [
      productServiceProvider.overrideWithValue(service),
      authProvider.overrideWith(
        (ref) => AuthNotifier(MockAuthService(), FakeTokenStorage()),
      ),
      ...emptySocialOverrides(),
    ],
    child: MaterialApp(theme: AppTheme.light, home: child),
  );

  void stubList(Future<PageableResponse<Product>> Function() answer) => when(
    () => service.getProducts(
      page: any(named: 'page'),
      search: any(named: 'search'),
      categoryId: any(named: 'categoryId'),
    ),
  ).thenAnswer((_) => answer());

  group('ProductsScreen', () {
    testWidgets('shows skeletons while loading, then products', (t) async {
      final c = Completer<PageableResponse<Product>>();
      stubList(() => c.future);
      await t.pumpWidget(app(const ProductsScreen()));
      await t.pump();
      expect(find.byType(ErrorRetryView), findsNothing);
      expect(find.byType(Skeleton), findsWidgets);
      expect(find.text('Name1'), findsNothing);

      c.complete(
        PageableResponse(
          content: [p(1)],
          totalPages: 1,
          totalElements: 1,
          pageNumber: 0,
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Name1'), findsOneWidget);
    });

    testWidgets('error shows ErrorRetryView; Retry reloads', (t) async {
      var fail = true;
      stubList(() async {
        if (fail) throw netErr();
        return PageableResponse(
          content: [p(2)],
          totalPages: 1,
          totalElements: 1,
          pageNumber: 0,
        );
      });
      await t.pumpWidget(app(const ProductsScreen()));
      await t.pumpAndSettle();
      expect(find.byType(ErrorRetryView), findsOneWidget);
      expect(find.text('errors.network'), findsOneWidget);

      fail = false;
      await t.tap(find.byType(FilledButton));
      await t.pumpAndSettle();
      expect(find.byType(ErrorRetryView), findsNothing);
      expect(find.text('Name2'), findsOneWidget);
    });

    testWidgets('empty result shows empty message key', (t) async {
      stubList(
        () async => PageableResponse(
          content: <Product>[],
          totalPages: 1,
          totalElements: 0,
          pageNumber: 0,
        ),
      );
      await t.pumpWidget(app(const ProductsScreen()));
      await t.pumpAndSettle();
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text('products.noProducts'), findsOneWidget);
    });

    testWidgets('categoryId and search params are applied to the controller', (
      t,
    ) async {
      stubList(
        () async => PageableResponse(
          content: [p(1)],
          totalPages: 1,
          totalElements: 1,
          pageNumber: 0,
        ),
      );
      await t.pumpWidget(
        app(const ProductsScreen(categoryId: 5, search: 'tv')),
      );
      await t.pumpAndSettle();
      verify(
        () => service.getProducts(page: 0, search: 'tv', categoryId: 5),
      ).called(greaterThanOrEqualTo(1));
      final field = t.widget<TextField>(find.byType(TextField));
      expect(field.controller!.text, 'tv');
    });

    testWidgets('autofocus flag focuses the search field', (t) async {
      stubList(
        () async => PageableResponse(
          content: [p(1)],
          totalPages: 1,
          totalElements: 1,
          pageNumber: 0,
        ),
      );
      await t.pumpWidget(app(const ProductsScreen(autofocus: true)));
      await t.pumpAndSettle();
      final field = t.widget<TextField>(find.byType(TextField));
      expect(field.focusNode!.hasFocus, isTrue);
    });

    testWidgets(
      'failed category change keeps list visible and shows snackbar',
      (t) async {
        var fail = false;
        when(
          () => service.getCategories(),
        ).thenAnswer((_) async => [Category(id: 5, name: 'Cat')]);
        stubList(() async {
          if (fail) throw netErr();
          return PageableResponse(
            content: [p(1)],
            totalPages: 1,
            totalElements: 1,
            pageNumber: 0,
          );
        });
        await t.pumpWidget(app(const ProductsScreen()));
        await t.pumpAndSettle();
        expect(find.text('Name1'), findsOneWidget);

        fail = true;
        await t.tap(find.text('Cat'));
        await t.pumpAndSettle();
        expect(find.byType(ErrorRetryView), findsNothing);
        expect(find.text('Name1'), findsOneWidget);
        expect(find.byType(SnackBar), findsOneWidget);
        expect(find.text('errors.network'), findsOneWidget);
      },
    );

    testWidgets('search field is initialised from notifier query', (t) async {
      stubList(
        () async => PageableResponse(
          content: [p(1)],
          totalPages: 1,
          totalElements: 1,
          pageNumber: 0,
        ),
      );
      await t.pumpWidget(app(const ProductsScreen(key: ValueKey('a'))));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), 'abc');
      await t.testTextInput.receiveAction(TextInputAction.search);
      await t.pumpAndSettle();

      await t.pumpWidget(app(const ProductsScreen(key: ValueKey('b'))));
      await t.pumpAndSettle();
      final field = t.widget<TextField>(find.byType(TextField));
      expect(field.controller!.text, 'abc');
    });

    testWidgets('all-categories chip uses products.all key', (t) async {
      when(
        () => service.getCategories(),
      ).thenAnswer((_) async => [Category(id: 5, name: 'Cat')]);
      stubList(
        () async => PageableResponse(
          content: [p(1)],
          totalPages: 1,
          totalElements: 1,
          pageNumber: 0,
        ),
      );
      await t.pumpWidget(app(const ProductsScreen()));
      await t.pumpAndSettle();
      expect(find.text('products.all'), findsOneWidget);
    });
  });

  group('ProductDetailScreen', () {
    testWidgets('loading then data', (t) async {
      final c = Completer<Product>();
      when(() => service.getProduct(7)).thenAnswer((_) => c.future);
      await t.pumpWidget(app(const ProductDetailScreen(productId: 7)));
      await t.pump();
      expect(find.byType(Skeleton), findsWidgets);

      c.complete(p(7));
      await t.pumpAndSettle();
      expect(find.text('Name7'), findsOneWidget);
    });

    testWidgets('error shows ErrorRetryView; Retry actually retries', (
      t,
    ) async {
      var fail = true;
      when(() => service.getProduct(7)).thenAnswer((_) async {
        if (fail) throw netErr();
        return p(7);
      });
      await t.pumpWidget(app(const ProductDetailScreen(productId: 7)));
      await t.pumpAndSettle();
      expect(find.byType(ErrorRetryView), findsOneWidget);

      fail = false;
      await t.tap(find.byType(FilledButton));
      await t.pumpAndSettle();
      expect(find.byType(ErrorRetryView), findsNothing);
      expect(find.text('Name7'), findsOneWidget);
      verify(() => service.getProduct(7)).called(2);
    });
  });
}
