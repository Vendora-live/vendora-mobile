import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/address.dart';
import 'package:vendora_mobile/core/services/address_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/features/individual/addresses/addresses_screen.dart';
import 'package:vendora_mobile/features/shared/widgets/empty_state.dart';
import 'package:vendora_mobile/features/shared/widgets/skeleton.dart';
import 'package:vendora_mobile/features/shared/widgets/error_retry_view.dart';

import '../../../support/signed_in.dart';

class MockAddressService extends Mock implements AddressService {}

const _home = Address(
  id: 1,
  city: 'Istanbul',
  district: 'Kadikoy',
  fullAddress: 'Moda Cad. 5',
  phoneNumber: '5551112233',
  zipCode: '34000',
);

void main() {
  late MockAddressService service;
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
  setUp(() => service = MockAddressService());

  Future<void> pump(WidgetTester t) => t.pumpWidget(
    ProviderScope(
      overrides: [
        ...signedInOverrides(),
        addressServiceProvider.overrideWithValue(service),
      ],
      child: MaterialApp(theme: AppTheme.light, home: const AddressesScreen()),
    ),
  );

  testWidgets('renders the address list', (t) async {
    when(() => service.getMyAddresses()).thenAnswer((_) async => [_home]);
    await pump(t);
    await t.pumpAndSettle();
    expect(find.text('Moda Cad. 5'), findsOneWidget);
    expect(find.textContaining('Kadikoy'), findsOneWidget);
    expect(find.byKey(const Key('address-add')), findsOneWidget);
  });

  testWidgets('empty list shows the empty state', (t) async {
    when(() => service.getMyAddresses()).thenAnswer((_) async => []);
    await pump(t);
    await t.pumpAndSettle();
    expect(find.byType(EmptyState), findsOneWidget);
    expect(find.text('addresses.empty'), findsOneWidget);
  });

  testWidgets('loading shows skeletons, not a spinner', (t) async {
    final gate = Completer<List<Address>>();
    when(() => service.getMyAddresses()).thenAnswer((_) => gate.future);
    await pump(t);
    await t.pump();
    expect(find.byType(Skeleton), findsWidgets);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    gate.complete([]);
    await t.pumpAndSettle();
  });

  testWidgets('error shows ErrorRetryView and retry reloads', (t) async {
    var calls = 0;
    when(() => service.getMyAddresses()).thenAnswer((_) async {
      if (calls++ == 0) {
        throw DioException(
          requestOptions: RequestOptions(path: '/a'),
          type: DioExceptionType.connectionError,
        );
      }
      return [_home];
    });
    await pump(t);
    await t.pumpAndSettle();
    expect(find.byType(ErrorRetryView), findsOneWidget);
    await t.tap(find.byType(FilledButton));
    await t.pumpAndSettle();
    expect(find.text('Moda Cad. 5'), findsOneWidget);
  });

  testWidgets('delete asks for confirmation, then removes', (t) async {
    when(() => service.getMyAddresses()).thenAnswer((_) async => [_home]);
    when(() => service.delete(1)).thenAnswer((_) async {});
    await pump(t);
    await t.pumpAndSettle();

    await t.tap(find.byKey(const Key('address-delete-1')));
    await t.pumpAndSettle();
    verifyNever(() => service.delete(any()));
    await t.tap(find.byKey(const Key('address-delete-confirm')));
    await t.pumpAndSettle();

    verify(() => service.delete(1)).called(1);
    expect(find.text('Moda Cad. 5'), findsNothing);
  });

  testWidgets('add opens the form sheet and saves a new address', (t) async {
    when(() => service.getMyAddresses()).thenAnswer((_) async => []);
    when(() => service.create(any())).thenAnswer((_) async => _home);
    await pump(t);
    await t.pumpAndSettle();

    await t.tap(find.byKey(const Key('address-add')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('address-city')), 'Istanbul');
    await t.enterText(find.byKey(const Key('address-district')), 'Kadikoy');
    await t.enterText(find.byKey(const Key('address-full')), 'Moda Cad. 5');
    await t.enterText(find.byKey(const Key('address-phone')), '5551112233');
    await t.enterText(find.byKey(const Key('address-zip')), '34000');
    await t.tap(find.byKey(const Key('address-save')));
    await t.pumpAndSettle();

    final input =
        verify(() => service.create(captureAny())).captured.single
            as AddressInput;
    expect(input.city, 'Istanbul');
    expect(input.zipCode, '34000');
    expect(find.text('Moda Cad. 5'), findsOneWidget);
  });

  testWidgets('saving an address confirms with a snackbar', (t) async {
    when(() => service.getMyAddresses()).thenAnswer((_) async => []);
    when(() => service.create(any())).thenAnswer((_) async => _home);
    await pump(t);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('address-add')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('address-city')), 'Istanbul');
    await t.enterText(find.byKey(const Key('address-district')), 'Kadikoy');
    await t.enterText(find.byKey(const Key('address-full')), 'Moda Cad. 5');
    await t.enterText(find.byKey(const Key('address-phone')), '5551112233');
    await t.enterText(find.byKey(const Key('address-zip')), '34000');
    await t.tap(find.byKey(const Key('address-save')));
    await t.pumpAndSettle();
    expect(find.text('addresses.saved'), findsOneWidget);
  });
}
