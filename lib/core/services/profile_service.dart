import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/api_client.dart';
import '../api/app_exception.dart';
import '../api/endpoints.dart';
import '../models/customer_profile.dart';

final Provider<ProfileService> profileServiceProvider =
    Provider<ProfileService>((ref) => ProfileService(ref.watch(dioProvider)));

class ProfileService {
  final Dio _dio;

  ProfileService(this._dio);

  Future<CustomerProfile> getMyProfile() async {
    final response = await _dio.get(Endpoints.myProfile);
    return CustomerProfile.fromJson(_payload(response.data));
  }

  /// The backend keeps an absent age but nulls an absent city/state/country,
  /// so callers pass the current values of every field they have.
  Future<CustomerProfile> updateMyProfile({
    required String firstName,
    required String lastName,
    int? age,
    String? city,
    String? state,
    String? country,
  }) async {
    final response = await _dio.put(
      Endpoints.updateMyProfile,
      data: {
        'firstName': firstName,
        'lastName': lastName,
        'age': ?age,
        'city': ?city,
        'state': ?state,
        'country': ?country,
      },
    );
    return CustomerProfile.fromJson(_payload(response.data));
  }

  Map<String, dynamic> _payload(dynamic data) {
    final payload = data is Map ? data['payload'] : null;
    if (payload is! Map<String, dynamic>) throw const UnknownException();
    return payload;
  }
}
