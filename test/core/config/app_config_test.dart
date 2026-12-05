import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/core/config/app_config.dart';

void main() {
  group('AppConfig.shouldInitStripe', () {
    test('false when key is empty', () {
      expect(AppConfig.shouldInitStripe(key: '', isMobile: true), isFalse);
    });
    test('false when not on mobile', () {
      expect(
        AppConfig.shouldInitStripe(key: 'pk_test_x', isMobile: false),
        isFalse,
      );
    });
    test('true when key set on mobile', () {
      expect(
        AppConfig.shouldInitStripe(key: 'pk_test_x', isMobile: true),
        isTrue,
      );
    });
  });

  test('no hardcoded Stripe key default', () {
    expect(AppConfig.stripePublishableKey, isEmpty);
  });
}
