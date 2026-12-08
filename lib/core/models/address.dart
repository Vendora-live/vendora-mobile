/// Backend DtoAddress (BaseDto id + address fields).
class Address {
  final int id;
  final String city;
  final String district;
  final String fullAddress;
  final String phoneNumber;
  final String? zipCode;

  const Address({
    required this.id,
    required this.city,
    required this.district,
    required this.fullAddress,
    required this.phoneNumber,
    this.zipCode,
  });

  factory Address.fromJson(Map<String, dynamic> json) => Address(
    id: (json['id'] as num).toInt(),
    city: json['city'] as String? ?? '',
    district: json['district'] as String? ?? '',
    fullAddress: json['fullAddress'] as String? ?? '',
    phoneNumber: json['phoneNumber'] as String? ?? '',
    zipCode: json['zipCode'] as String?,
  );
}

/// Backend DtoAddressRequest body.
class AddressInput {
  final String city;
  final String district;
  final String fullAddress;
  final String phoneNumber;
  final String? zipCode;

  const AddressInput({
    required this.city,
    required this.district,
    required this.fullAddress,
    required this.phoneNumber,
    this.zipCode,
  });

  Map<String, dynamic> toJson() => {
    'city': city,
    'district': district,
    'fullAddress': fullAddress,
    'phoneNumber': phoneNumber,
    if (zipCode != null && zipCode!.isNotEmpty) 'zipCode': zipCode,
  };
}
