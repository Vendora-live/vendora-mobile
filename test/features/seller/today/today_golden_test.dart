import 'package:flutter/material.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/store.dart';
import 'package:vendora_mobile/core/models/store_summary.dart';
import 'package:vendora_mobile/core/services/seller_service.dart';
import 'package:vendora_mobile/core/services/store_service.dart';
import 'package:vendora_mobile/core/theme/seller_theme.dart';
import 'package:vendora_mobile/features/seller/today/today_screen.dart';

import '../../../support/screen_golden.dart';
import '../../../support/signed_in.dart';

class _MockSellerService extends Mock implements SellerService {}

class _MockStoreService extends Mock implements StoreService {}

void main() {
  final seller = _MockSellerService();
  final stores = _MockStoreService();
  when(() => seller.getSummary(7)).thenAnswer(
    (_) async => const StoreSummary(
      toShip: 4,
      pendingRefunds: 2,
      unansweredQuestions: 0,
      lowStock: 3,
      todaySales: 4250,
    ),
  );
  when(
    () => stores.getStore(7),
  ).thenAnswer((_) async => const Store(id: 7, name: 'Acme Home'));
  when(
    () => stores.getScore(7),
  ).thenAnswer((_) async => const StoreScore(overall: 4.6, totalReviews: 31));

  screenGolden(
    'seller_today',
    overrides: [
      ...signedInOverrides(role: 'CORPORATE', storeId: 7),
      sellerServiceProvider.overrideWithValue(seller),
      storeServiceProvider.overrideWithValue(stores),
    ],
    home: () => Builder(
      builder: (context) => Theme(
        data: sellerTheme(Theme.of(context)),
        child: const Scaffold(body: TodayScreen()),
      ),
    ),
  );
}
