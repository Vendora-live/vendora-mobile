import 'package:flutter/material.dart';
import 'package:vendora_mobile/core/services/store_service.dart';
import 'package:vendora_mobile/features/individual/stores/store_detail_screen.dart';
import 'package:vendora_mobile/features/individual/stores/stores_screen.dart';
import 'package:vendora_mobile/features/shared/sheets/store_review_sheet.dart';

import '../../../support/golden_screen.dart';
import 'store_fixtures.dart';

// Test-only copy of plans/phase-3-b-i18n.json (merged into assets/i18n later).
const _i18n = ['test/features/individual/stores/i18n_stores.json'];

void main() {
  final service = MockStoreService();
  stubStoreService(service);
  final overrides = [storeServiceProvider.overrideWithValue(service)];

  screenGolden(
    'stores_screen',
    () => const StoresScreen(),
    overrides: overrides,
    extraI18n: _i18n,
  );
  screenGolden(
    'store_detail_screen',
    () => const StoreDetailScreen(storeId: 2),
    overrides: overrides,
    extraI18n: _i18n,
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
    extraI18n: _i18n,
    height: 760,
  );
}
