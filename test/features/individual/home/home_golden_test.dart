import 'package:vendora_mobile/features/individual/home/home_screen.dart';
import 'package:vendora_mobile/features/individual/products/products_controller.dart';

import '../products/screen_golden.dart';

void main() {
  screenGolden(
    'home_screen',
    () => const HomeScreen(),
    overrides: [
      homeProductListProvider.overrideWith(FakeListNotifier.new),
      fakeCategoriesOverride,
    ],
    height: 900,
  );
}
