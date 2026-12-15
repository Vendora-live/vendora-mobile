import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:vendora_mobile/core/api/app_exception.dart';
import 'package:vendora_mobile/core/models/two_factor.dart';
import 'package:vendora_mobile/core/services/two_factor_service.dart';

const _codes = [
  'aaaa-bbbb',
  'cccc-dddd',
  'eeee-ffff',
  'gggg-hhhh',
  'iiii-jjjj',
  'kkkk-llll',
  'mmmm-nnnn',
  'oooo-pppp',
  'qqqq-rrrr',
  'ssss-tttt',
];

void main() {
  late Dio dio;
  late DioAdapter adapter;
  late TwoFactorService service;

  setUp(() {
    dio = Dio(BaseOptions(baseUrl: 'http://test.local'));
    adapter = DioAdapter(dio: dio);
    dio.httpClientAdapter = adapter;
    service = TwoFactorService(dio);
  });

  group('models', () {
    test('TwoFactorStatus.fromJson', () {
      final s = TwoFactorStatus.fromJson({
        'enabled': true,
        'recoveryCodesLeft': 7,
      });
      expect(s.enabled, isTrue);
      expect(s.recoveryCodesLeft, 7);
    });

    test('TwoFactorStatus.fromJson defaults a missing count to 0', () {
      final s = TwoFactorStatus.fromJson({'enabled': false});
      expect(s.enabled, isFalse);
      expect(s.recoveryCodesLeft, 0);
    });

    test('TwoFactorSetup.fromJson', () {
      final s = TwoFactorSetup.fromJson({
        'qrImageUrl': 'data:image/png;base64,AAAA',
        'secret': 'JBSWY3DPEHPK3PXP',
      });
      expect(s.qrImageUrl, 'data:image/png;base64,AAAA');
      expect(s.secret, 'JBSWY3DPEHPK3PXP');
    });
  });

  test('status -> GET /api/users/2fa/status', () async {
    adapter.onGet(
      '/api/users/2fa/status',
      (s) => s.reply(200, {
        'payload': {'enabled': true, 'recoveryCodesLeft': 10},
      }),
    );
    final st = await service.status();
    expect(st.enabled, isTrue);
    expect(st.recoveryCodesLeft, 10);
  });

  test('setup -> GET /api/users/2fa/setup', () async {
    adapter.onGet(
      '/api/users/2fa/setup',
      (s) => s.reply(200, {
        'payload': {'qrImageUrl': 'data:image/png;base64,AAAA', 'secret': 'S'},
      }),
    );
    final setup = await service.setup();
    expect(setup.secret, 'S');
  });

  test('enable -> POST /api/users/2fa/enable {code}', () async {
    adapter.onPost(
      '/api/users/2fa/enable',
      (s) => s.reply(200, {
        'payload': {'recoveryCodes': _codes},
      }),
      data: {'code': '123456'},
    );
    expect(await service.enable('123456'), _codes);
  });

  test('regenerate -> POST /api/users/2fa/recovery-codes {code}', () async {
    adapter.onPost(
      '/api/users/2fa/recovery-codes',
      (s) => s.reply(200, {
        'payload': {'recoveryCodes': _codes},
      }),
      data: {'code': 'abcd-efgh'},
    );
    expect(await service.regenerate('abcd-efgh'), _codes);
  });

  test('disable -> POST /api/users/2fa/disable {code}', () async {
    adapter.onPost(
      '/api/users/2fa/disable',
      (s) => s.reply(200, {'payload': null}),
      data: {'code': '654321'},
    );
    await service.disable('654321');
  });

  test('a 400 keeps the backend errorKey', () async {
    adapter.onPost(
      '/api/users/2fa/enable',
      (s) => s.reply(400, {
        'exception': {
          'errorKey': 'TWO_FACTOR_INVALID_CODE',
          'message': 'bad code',
        },
      }),
      data: {'code': '000000'},
    );
    await expectLater(
      service.enable('000000'),
      throwsA(
        isA<DioException>().having(
          (e) => AppException.from(e),
          'mapped',
          isA<ValidationException>().having(
            (v) => v.errorKey,
            'errorKey',
            'TWO_FACTOR_INVALID_CODE',
          ),
        ),
      ),
    );
  });
}
