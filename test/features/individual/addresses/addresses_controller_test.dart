import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/auth/token_storage.dart';
import 'package:vendora_mobile/core/models/address.dart';
import 'package:vendora_mobile/core/services/address_service.dart';
import 'package:vendora_mobile/core/services/auth_service.dart';
import 'package:vendora_mobile/features/individual/addresses/addresses_controller.dart';
import 'package:vendora_mobile/features/shared/providers/auth_provider.dart';

import '../../../support/fake_token_storage.dart';

class MockAddressService extends Mock implements AddressService {}

class MockAuthService extends Mock implements AuthService {}

Address _addr(int id) => Address(
  id: id,
  city: 'Istanbul',
  district: 'Kadikoy',
  fullAddress: 'Street $id',
  phoneNumber: '555',
);

const _input = AddressInput(
  city: 'Istanbul',
  district: 'Kadikoy',
  fullAddress: 'Street 2',
  phoneNumber: '555',
);

DioException _netError() => DioException(
  requestOptions: RequestOptions(path: '/addresses'),
  type: DioExceptionType.connectionError,
);

void main() {
  late MockAddressService service;
  late MockAuthService authService;
  late FakeTokenStorage tokens;

  ProviderContainer makeContainer() {
    final c = ProviderContainer(
      overrides: [
        addressServiceProvider.overrideWithValue(service),
        authServiceProvider.overrideWithValue(authService),
        tokenStorageProvider.overrideWithValue(tokens),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  Future<ProviderContainer> loggedIn() async {
    final c = makeContainer();
    await c.read(authProvider.notifier).initFuture;
    return c;
  }

  setUp(() {
    service = MockAddressService();
    authService = MockAuthService();
    tokens = FakeTokenStorage()
      ..meta = {'userId': 1, 'email': 'a@b.c', 'role': 'INDIVIDUAL'};
    when(() => authService.logout()).thenAnswer((_) async {});
  });

  test('loads the addresses of the signed-in user', () async {
    when(() => service.getMyAddresses()).thenAnswer((_) async => [_addr(1)]);
    final c = await loggedIn();

    final list = await c.read(addressesProvider.future);

    expect(list.map((a) => a.id), [1]);
  });

  test('signed-out user gets an empty list and no request', () async {
    tokens.meta = null;
    final c = await loggedIn();

    expect(await c.read(addressesProvider.future), isEmpty);
    verifyNever(() => service.getMyAddresses());
  });

  test('load() failure becomes AsyncError and load() retries', () async {
    var calls = 0;
    when(() => service.getMyAddresses()).thenAnswer((_) async {
      if (calls++ == 0) throw _netError();
      return [_addr(1)];
    });
    final c = await loggedIn();
    await expectLater(c.read(addressesProvider.future), throwsA(anything));
    expect(c.read(addressesProvider).hasError, isTrue);

    await c.read(addressesProvider.notifier).load();

    expect(c.read(addressesProvider).valueOrNull?.length, 1);
  });

  test('add appends the created address and returns it', () async {
    when(() => service.getMyAddresses()).thenAnswer((_) async => [_addr(1)]);
    when(() => service.create(_input)).thenAnswer((_) async => _addr(2));
    final c = await loggedIn();
    await c.read(addressesProvider.future);

    final created = await c.read(addressesProvider.notifier).add(_input);

    expect(created.id, 2);
    expect(c.read(addressesProvider).valueOrNull?.map((a) => a.id), [1, 2]);
  });

  test('edit replaces the address in the list', () async {
    when(
      () => service.getMyAddresses(),
    ).thenAnswer((_) async => [_addr(1), _addr(2)]);
    when(() => service.update(2, _input)).thenAnswer(
      (_) async => Address(
        id: 2,
        city: 'Ankara',
        district: 'Cankaya',
        fullAddress: 'New',
        phoneNumber: '1',
      ),
    );
    final c = await loggedIn();
    await c.read(addressesProvider.future);

    await c.read(addressesProvider.notifier).edit(2, _input);

    final list = c.read(addressesProvider).valueOrNull!;
    expect(list.map((a) => a.id), [1, 2]);
    expect(list[1].city, 'Ankara');
  });

  test('remove drops the address from the list', () async {
    when(
      () => service.getMyAddresses(),
    ).thenAnswer((_) async => [_addr(1), _addr(2)]);
    when(() => service.delete(1)).thenAnswer((_) async {});
    final c = await loggedIn();
    await c.read(addressesProvider.future);

    await c.read(addressesProvider.notifier).remove(1);

    expect(c.read(addressesProvider).valueOrNull?.map((a) => a.id), [2]);
  });

  test('mutation keeps previous data while in flight', () async {
    when(() => service.getMyAddresses()).thenAnswer((_) async => [_addr(1)]);
    final gate = Completer<void>();
    when(() => service.delete(1)).thenAnswer((_) => gate.future);
    final c = await loggedIn();
    await c.read(addressesProvider.future);

    final pending = c.read(addressesProvider.notifier).remove(1);

    final mid = c.read(addressesProvider);
    expect(mid.isLoading, isTrue);
    expect(mid.valueOrNull?.length, 1);

    gate.complete();
    await pending;
    expect(c.read(addressesProvider).valueOrNull, isEmpty);
  });

  test('failed mutation restores the previous list and rethrows', () async {
    when(() => service.getMyAddresses()).thenAnswer((_) async => [_addr(1)]);
    when(() => service.create(_input)).thenThrow(_netError());
    final c = await loggedIn();
    await c.read(addressesProvider.future);

    await expectLater(
      c.read(addressesProvider.notifier).add(_input),
      throwsA(isA<DioException>()),
    );

    final s = c.read(addressesProvider);
    expect(s.hasError, isFalse);
    expect(s.valueOrNull?.map((a) => a.id), [1]);
  });

  test('logout resets the list; late mutation result is dropped', () async {
    when(() => service.getMyAddresses()).thenAnswer((_) async => [_addr(1)]);
    final gate = Completer<Address>();
    when(() => service.create(_input)).thenAnswer((_) => gate.future);
    final c = await loggedIn();
    await c.read(addressesProvider.future);

    final pending = c.read(addressesProvider.notifier).add(_input);
    c.read(authProvider.notifier).clearSession();
    expect(await c.read(addressesProvider.future), isEmpty);
    gate.complete(_addr(2));
    await pending;

    expect(c.read(addressesProvider).valueOrNull, isEmpty);
  });

  test('load() with no signed-in user never calls the service', () async {
    tokens.meta = null;
    final c = await loggedIn();
    await c.read(addressesProvider.future);

    await c.read(addressesProvider.notifier).load();

    verifyNever(() => service.getMyAddresses());
    expect(c.read(addressesProvider).valueOrNull, isEmpty);
  });
}
