import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/address.dart';
import 'package:vendora_mobile/core/services/address_service.dart';
import 'package:vendora_mobile/features/individual/addresses/addresses_screen.dart';

import '../../../support/screen_golden.dart';
import '../../../support/signed_in.dart';

class _MockAddressService extends Mock implements AddressService {}

void main() {
  final service = _MockAddressService();
  when(() => service.getMyAddresses()).thenAnswer(
    (_) async => const [
      Address(
        id: 1,
        city: 'Istanbul',
        district: 'Kadikoy',
        fullAddress: 'Moda Cad. No 5 Daire 3',
        phoneNumber: '5551112233',
        zipCode: '34710',
      ),
      Address(
        id: 2,
        city: 'Ankara',
        district: 'Cankaya',
        fullAddress: 'Tunali Hilmi Cad. 12',
        phoneNumber: '5554445566',
        zipCode: '06680',
      ),
    ],
  );

  screenGolden(
    'addresses',
    overrides: [
      ...signedInOverrides(),
      addressServiceProvider.overrideWithValue(service),
    ],
    home: () => const AddressesScreen(),
  );
}
