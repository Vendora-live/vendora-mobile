import 'package:alchemist/alchemist.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/core/models/category.dart';
import 'package:vendora_mobile/core/models/product.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/services/auth_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/features/shared/providers/auth_provider.dart';
import 'package:vendora_mobile/features/individual/products/products_controller.dart';

import '../../../support/fake_token_storage.dart';
import '../../../support/goldens.dart';

class _MockAuthService extends Mock implements AuthService {}

/// Fake data, no network: seeds the list state with products that fall back
/// to the bundled category assets.
List<Product> fakeProducts() => [
  for (var i = 1; i <= 6; i++)
    Product(
      id: i,
      name: 'Wireless headphones model $i with a long name',
      unitPrice: 1299.5 + i,
      stockQuantity: 5,
      storeName: 'Acme Store',
      categoryName: i.isEven ? 'Electronics' : 'Furniture',
      description: 'Comfortable over-ear headphones with long battery life.',
    ),
];

const fakeCategories = [
  Category(id: 1, name: 'Electronics'),
  Category(id: 2, name: 'Furniture'),
  Category(id: 3, name: 'Apparel'),
  Category(id: 4, name: 'Books & Media'),
  Category(id: 5, name: 'Zzz'),
];

class FakeListNotifier extends ProductListNotifier {
  @override
  Future<ProductListState> build() async =>
      ProductListState(products: fakeProducts(), nextPage: 1, hasMore: false);
}

final fakeCategoriesOverride = categoriesProvider.overrideWith(
  (ref) async => fakeCategories,
);

/// Light + dark golden of a full screen at 360x[height] dp.
void screenGolden(
  String name,
  Widget Function() screen, {
  required List<Override> overrides,
  double height = 800,
}) {
  goldenTest(
    skip: skipGoldens,
    name,
    fileName: name,
    pumpBeforeTest: (tester) async {
      await precacheImages(tester);
      await tester.pumpAndSettle();
    },
    builder: () => GoldenTestGroup(
      children: [
        for (final t in [('light', AppTheme.light), ('dark', AppTheme.dark)])
          GoldenTestScenario(
            name: t.$1,
            child: SizedBox(
              width: 360,
              height: height,
              child: ProviderScope(
                overrides: [
                  authProvider.overrideWith(
                    (ref) =>
                        AuthNotifier(_MockAuthService(), FakeTokenStorage()),
                  ),
                  ...overrides,
                ],
                child: MaterialApp(
                  debugShowCheckedModeBanner: false,
                  theme: t.$2,
                  builder: (context, c) => MediaQuery(
                    data: MediaQuery.of(
                      context,
                    ).copyWith(disableAnimations: true),
                    child: c!,
                  ),
                  home: screen(),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
