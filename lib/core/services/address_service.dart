import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/api_client.dart';
import '../api/app_exception.dart';
import '../api/endpoints.dart';
import '../models/address.dart';
import '../models/api_response.dart';

final addressServiceProvider = Provider<AddressService>((ref) {
  return AddressService(ref.watch(dioProvider));
});

class AddressService {
  final Dio _dio;

  AddressService(this._dio);

  Future<List<Address>> getMyAddresses() async {
    final response = await _dio.get(
      Endpoints.myAddresses,
      queryParameters: {'pageNumber': 0, 'pageSize': 100},
    );
    final payload = _payload(response.data);
    return PageableResponse<Address>.fromJson(
      payload,
      Address.fromJson,
    ).content;
  }

  Future<Address> create(AddressInput input) async {
    final response = await _dio.post(Endpoints.addresses, data: input.toJson());
    return Address.fromJson(_payload(response.data));
  }

  Future<Address> update(int id, AddressInput input) async {
    final response = await _dio.put(
      Endpoints.addressDetail(id),
      data: input.toJson(),
    );
    return Address.fromJson(_payload(response.data));
  }

  Future<void> delete(int id) async {
    await _dio.delete(Endpoints.addressDetail(id));
  }

  Map<String, dynamic> _payload(dynamic data) {
    final payload = data is Map ? data['payload'] : null;
    if (payload is! Map<String, dynamic>) throw const UnknownException();
    return payload;
  }
}
