import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:vendora_mobile/core/api/app_exception.dart';
import 'package:vendora_mobile/core/models/address.dart';
import 'package:vendora_mobile/core/services/address_service.dart';

const _addr = {
  'id': 9,
  'createdAt': '2026-12-01T10:00:00',
  'updatedAt': '2026-12-01T10:00:00',
  'city': 'Istanbul',
  'district': 'Kadikoy',
  'fullAddress': 'Moda Cd. 12/3',
  'phoneNumber': '5551112233',
  'zipCode': '34710',
};

const _input = AddressInput(
  city: 'Istanbul',
  district: 'Kadikoy',
  fullAddress: 'Moda Cd. 12/3',
  phoneNumber: '5551112233',
  zipCode: '34710',
);

void main() {
  late Dio dio;
  late DioAdapter adapter;
  late AddressService service;

  setUp(() {
    dio = Dio(BaseOptions(baseUrl: 'http://test.local'));
    adapter = DioAdapter(dio: dio);
    dio.httpClientAdapter = adapter;
    service = AddressService(dio);
  });

  test(
    'getMyAddresses -> GET my-addresses pageNumber 0 pageSize 100',
    () async {
      adapter.onGet(
        '/api/addresses/my-addresses',
        (s) => s.reply(200, {
          'payload': {
            'content': [_addr],
            'pageNumber': 0,
            'pageSize': 100,
            'totalElement': 1,
          },
        }),
        queryParameters: {'pageNumber': 0, 'pageSize': 100},
      );
      final list = await service.getMyAddresses();
      expect(list.single.id, 9);
      expect(list.single.city, 'Istanbul');
    },
  );

  test('create -> POST /api/addresses with body', () async {
    adapter.onPost(
      '/api/addresses',
      (s) => s.reply(200, {'payload': _addr}),
      data: _input.toJson(),
    );
    final a = await service.create(_input);
    expect(a.id, 9);
  });

  test('update -> PUT /api/addresses/9 with body', () async {
    adapter.onPut(
      '/api/addresses/9',
      (s) => s.reply(200, {'payload': _addr}),
      data: _input.toJson(),
    );
    final a = await service.update(9, _input);
    expect(a.fullAddress, 'Moda Cd. 12/3');
  });

  test('delete -> DELETE /api/addresses/9, tolerates no payload', () async {
    adapter.onDelete('/api/addresses/9', (s) => s.reply(200, {}));
    await service.delete(9);
  });

  test('null payload throws typed AppException', () async {
    adapter.onPost(
      '/api/addresses',
      (s) => s.reply(200, {'payload': null, 'errorMessage': 'boom'}),
      data: _input.toJson(),
    );
    await expectLater(service.create(_input), throwsA(isA<AppException>()));
  });

  test('null list payload throws typed AppException', () async {
    adapter.onGet(
      '/api/addresses/my-addresses',
      (s) => s.reply(200, {'payload': null}),
      queryParameters: {'pageNumber': 0, 'pageSize': 100},
    );
    await expectLater(service.getMyAddresses(), throwsA(isA<AppException>()));
  });
}
