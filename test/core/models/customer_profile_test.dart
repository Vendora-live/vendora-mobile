import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/core/models/customer_profile.dart';

// Shaped exactly like backend DtoCustomerProfile (BaseDto + fields).
const _json = {
  'id': 4,
  'createdAt': '2026-12-01T10:00:00',
  'updatedAt': '2026-12-02T10:00:00',
  'firstName': 'Ada',
  'lastName': 'Lovelace',
  'age': 36,
  'city': 'Istanbul',
  'state': 'TR-34',
  'country': 'Turkey',
  'membershipType': 'STANDARD',
  'userId': 1,
};

void main() {
  test('fromJson maps every DtoCustomerProfile field', () {
    final p = CustomerProfile.fromJson(_json);
    expect(p.id, 4);
    expect(p.firstName, 'Ada');
    expect(p.lastName, 'Lovelace');
    expect(p.age, 36);
    expect(p.city, 'Istanbul');
    expect(p.state, 'TR-34');
    expect(p.country, 'Turkey');
    expect(p.membershipType, 'STANDARD');
    expect(p.userId, 1);
    expect(p.fullName, 'Ada Lovelace');
  });

  test('null names give an empty fullName', () {
    final p = CustomerProfile.fromJson({
      ..._json,
      'firstName': null,
      'lastName': null,
    });
    expect(p.firstName, isNull);
    expect(p.fullName, '');
  });

  test('fullName with only a first name has no stray space', () {
    final p = CustomerProfile.fromJson({..._json, 'lastName': null});
    expect(p.fullName, 'Ada');
  });
}
