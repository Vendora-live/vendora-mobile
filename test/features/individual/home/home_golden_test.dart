import 'package:vendora_mobile/core/services/store_service.dart';
import 'package:vendora_mobile/features/individual/home/home_screen.dart';
import 'package:vendora_mobile/features/individual/products/products_controller.dart';

import '../products/screen_golden.dart';
import '../stores/store_fixtures.dart';

void main() {
  final stores = MockStoreService();
  stubStoreService(stores);
  screenGolden(
    'home_screen',
    () => const HomeScreen(),
    overrides: [
      homeProductListProvider.overrideWith(FakeListNotifier.new),
      fakeCategoriesOverride,
      storeServiceProvider.overrideWithValue(stores),
    ],
    height: 900,
  );
}
