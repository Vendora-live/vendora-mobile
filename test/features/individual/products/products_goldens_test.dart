import 'package:vendora_mobile/core/models/product.dart';
import 'package:vendora_mobile/features/individual/products/product_detail_screen.dart';
import 'package:vendora_mobile/features/individual/products/products_controller.dart';
import 'package:vendora_mobile/features/individual/products/products_screen.dart';

import '../../../support/social_overrides.dart';
import 'screen_golden.dart';

class _FakeDetail extends ProductDetailNotifier {
  @override
  Future<Product> build(int arg) async => fakeProducts().first;
}

void main() {
  screenGolden(
    'products_list_screen',
    () => const ProductsScreen(),
    overrides: [
      productListProvider.overrideWith(FakeListNotifier.new),
      fakeCategoriesOverride,
    ],
  );

  screenGolden(
    'product_detail_screen',
    () => const ProductDetailScreen(productId: 1),
    overrides: [
      productDetailProvider.overrideWith(_FakeDetail.new),
      ...emptySocialOverrides(),
    ],
  );
}
