import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/store.dart';
import 'package:vendora_mobile/core/services/store_service.dart';
import 'package:vendora_mobile/core/theme/seller_theme.dart';
import 'package:vendora_mobile/features/seller/account/seller_account_screen.dart';
import 'package:vendora_mobile/features/shared/providers/auth_provider.dart';

import '../../../support/screen_golden.dart';
import '../../../support/signed_in.dart';

class _MockStoreService extends Mock implements StoreService {}

class _AuthReady extends ConsumerWidget {
  const _AuthReady({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(authInitProvider).hasValue ? child : const SizedBox.shrink();
}

void main() {
  final store = _MockStoreService();
  when(
    () => store.getStore(7),
  ).thenAnswer((_) async => const Store(id: 7, name: 'Acme Store'));
  when(
    () => store.getScore(7),
  ).thenAnswer((_) async => const StoreScore(overall: 4.6, totalReviews: 31));

  screenGolden(
    'seller_account_screen',
    height: 800,
    overrides: [
      storeServiceProvider.overrideWithValue(store),
      ...signedInOverrides(role: 'CORPORATE', storeId: 7),
    ],
    home: () => Builder(
      builder: (context) => Theme(
        data: sellerTheme(Theme.of(context)),
        child: const _AuthReady(child: SellerAccountScreen()),
      ),
    ),
  );
}
