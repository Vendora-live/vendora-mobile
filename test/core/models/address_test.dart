import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/core/models/address.dart';

void main() {
  test('Address.fromJson parses a DtoAddress-shaped payload', () {
    final a = Address.fromJson({
      'id': 9,
      'createdAt': '2026-12-01T10:00:00',
      'updatedAt': '2026-12-01T10:00:00',
      'city': 'Istanbul',
      'district': 'Kadikoy',
      'fullAddress': 'Moda Cd. 12/3',
      'phoneNumber': '5551112233',
      'zipCode': '34710',
    });
    expect(a.id, 9);
    expect(a.city, 'Istanbul');
    expect(a.district, 'Kadikoy');
    expect(a.fullAddress, 'Moda Cd. 12/3');
    expect(a.phoneNumber, '5551112233');
    expect(a.zipCode, '34710');
  });

  test('Address.fromJson tolerates null zipCode', () {
    final a = Address.fromJson({
      'id': 1,
      'city': 'A',
      'district': 'B',
      'fullAddress': 'C',
      'phoneNumber': 'D',
      'zipCode': null,
    });
    expect(a.zipCode, isNull);
  });

  test('AddressInput.toJson sends all fields incl. zipCode', () {
    const i = AddressInput(
      city: 'A',
      district: 'B',
      fullAddress: 'C',
      phoneNumber: 'D',
      zipCode: '34000',
    );
    expect(i.toJson(), {
      'city': 'A',
      'district': 'B',
      'fullAddress': 'C',
      'phoneNumber': 'D',
      'zipCode': '34000',
    });
  });

  test('AddressInput.toJson omits zipCode when null or empty', () {
    const base = {
      'city': 'A',
      'district': 'B',
      'fullAddress': 'C',
      'phoneNumber': 'D',
    };
    expect(
      const AddressInput(
        city: 'A',
        district: 'B',
        fullAddress: 'C',
        phoneNumber: 'D',
      ).toJson(),
      base,
    );
    expect(
      const AddressInput(
        city: 'A',
        district: 'B',
        fullAddress: 'C',
        phoneNumber: 'D',
        zipCode: '',
      ).toJson(),
      base,
    );
  });
}
