import 'package:flutter/material.dart';
import 'package:vendora_mobile/core/services/store_service.dart';
import 'package:vendora_mobile/features/individual/stores/store_detail_screen.dart';
import 'package:vendora_mobile/features/individual/stores/stores_screen.dart';
import 'package:vendora_mobile/features/shared/providers/auth_provider.dart';
import 'package:vendora_mobile/features/shared/sheets/store_review_sheet.dart';

import '../../../support/fake_token_storage.dart';
import '../../../support/golden_screen.dart';
import '../../../support/signed_in.dart';
import '../../../support/social_overrides.dart';
import 'store_fixtures.dart';

void main() {
  final service = MockStoreService();
  stubStoreService(service);
  // Product tiles carry the favourites heart (task C).
  final overrides = [
    storeServiceProvider.overrideWithValue(service),
    ...emptySocialOverrides(),
    // Guest: no secure-storage read in goldens.
    authProvider.overrideWith(
      (ref) => AuthNotifier(MockAuthService(), FakeTokenStorage()),
    ),
  ];

  screenGolden(
    'stores_screen',
    () => const StoresScreen(),
    overrides: overrides,
  );
  screenGolden(
    'store_detail_screen',
    () => const StoreDetailScreen(storeId: 2),
    overrides: overrides,
    height: 820,
  );
  screenGolden(
    'store_review_sheet',
    () => const Scaffold(
      body: Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: EdgeInsets.only(top: 24),
          child: StoreReviewForm(storeId: 2, storeName: 'TeknoMarket'),
        ),
      ),
    ),
    overrides: overrides,
    height: 760,
  );
}
