import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/address.dart';
import 'package:vendora_mobile/core/services/address_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/features/individual/addresses/address_form_sheet.dart';

import '../../../support/signed_in.dart';

class MockAddressService extends Mock implements AddressService {}

void main() {
  setUpAll(
    () => registerFallbackValue(
      const AddressInput(
        city: '',
        district: '',
        fullAddress: '',
        phoneNumber: '',
      ),
    ),
  );

  testWidgets('empty required fields block saving and show errors', (t) async {
    final service = MockAddressService();
    when(() => service.getMyAddresses()).thenAnswer((_) async => []);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          ...signedInOverrides(),
          addressServiceProvider.overrideWithValue(service),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showAddressFormSheet(context),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();

    await t.tap(find.byKey(const Key('address-save')));
    await t.pumpAndSettle();

    expect(find.text('addresses.required'), findsNWidgets(5));
    verifyNever(() => service.create(any()));
  });

  testWidgets('zip code is required: all other fields filled still blocks', (
    t,
  ) async {
    final service = MockAddressService();
    when(() => service.getMyAddresses()).thenAnswer((_) async => []);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          ...signedInOverrides(),
          addressServiceProvider.overrideWithValue(service),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showAddressFormSheet(context),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('address-city')), 'a');
    await t.enterText(find.byKey(const Key('address-district')), 'b');
    await t.enterText(find.byKey(const Key('address-full')), 'c');
    await t.enterText(find.byKey(const Key('address-phone')), 'd');
    await t.tap(find.byKey(const Key('address-save')));
    await t.pumpAndSettle();

    expect(find.text('addresses.required'), findsOneWidget);
    verifyNever(() => service.create(any()));
  });
}
