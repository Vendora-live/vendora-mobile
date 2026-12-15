/// Backend DtoCustomerProfile (BaseDto id + profile fields). Names may be null
/// for accounts created before names were required.
class CustomerProfile {
  final int id;
  final String? firstName;
  final String? lastName;
  final int? age;
  final String? city;
  final String? state;
  final String? country;
  final String? membershipType;
  final int? userId;

  const CustomerProfile({
    required this.id,
    this.firstName,
    this.lastName,
    this.age,
    this.city,
    this.state,
    this.country,
    this.membershipType,
    this.userId,
  });

  factory CustomerProfile.fromJson(Map<String, dynamic> json) =>
      CustomerProfile(
        id: (json['id'] as num).toInt(),
        firstName: json['firstName'] as String?,
        lastName: json['lastName'] as String?,
        age: (json['age'] as num?)?.toInt(),
        city: json['city'] as String?,
        state: json['state'] as String?,
        country: json['country'] as String?,
        membershipType: json['membershipType'] as String?,
        userId: (json['userId'] as num?)?.toInt(),
      );

  /// "First Last", or whichever part exists, or '' when both are missing.
  String get fullName => [
    firstName,
    lastName,
  ].where((n) => n != null && n.trim().isNotEmpty).join(' ');
}
