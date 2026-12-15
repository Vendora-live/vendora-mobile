import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:vendora_mobile/core/api/app_exception.dart';
import 'package:vendora_mobile/core/services/profile_service.dart';

const _profile = {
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
  late Dio dio;
  late DioAdapter adapter;
  late ProfileService service;

  setUp(() {
    dio = Dio(BaseOptions(baseUrl: 'http://test.local'));
    adapter = DioAdapter(dio: dio);
    dio.httpClientAdapter = adapter;
    service = ProfileService(dio);
  });

  test('getMyProfile -> GET /api/customer-profiles/my-profile', () async {
    adapter.onGet(
      '/api/customer-profiles/my-profile',
      (s) => s.reply(200, {'status': 200, 'payload': _profile}),
    );
    final p = await service.getMyProfile();
    expect(p.fullName, 'Ada Lovelace');
    expect(p.city, 'Istanbul');
  });

  test('getMyProfile without payload throws an AppException', () async {
    adapter.onGet(
      '/api/customer-profiles/my-profile',
      (s) => s.reply(200, {'status': 200, 'payload': null}),
    );
    await expectLater(service.getMyProfile(), throwsA(isA<AppException>()));
  });

  test(
    'updateMyProfile -> PUT my-profile/update with names and current values',
    () async {
      adapter.onPut(
        '/api/customer-profiles/my-profile/update',
        (s) => s.reply(200, {
          'status': 200,
          'payload': {..._profile, 'firstName': 'Grace', 'lastName': 'Hopper'},
        }),
        data: {
          'firstName': 'Grace',
          'lastName': 'Hopper',
          'age': 36,
          'city': 'Istanbul',
          'state': 'TR-34',
          'country': 'Turkey',
        },
      );
      final p = await service.updateMyProfile(
        firstName: 'Grace',
        lastName: 'Hopper',
        age: 36,
        city: 'Istanbul',
        state: 'TR-34',
        country: 'Turkey',
      );
      expect(p.fullName, 'Grace Hopper');
    },
  );

  test('updateMyProfile omits fields the app does not have', () async {
    adapter.onPut(
      '/api/customer-profiles/my-profile/update',
      (s) => s.reply(200, {'status': 200, 'payload': _profile}),
      data: {'firstName': 'Ada', 'lastName': 'Lovelace'},
    );
    await service.updateMyProfile(firstName: 'Ada', lastName: 'Lovelace');
  });
}
