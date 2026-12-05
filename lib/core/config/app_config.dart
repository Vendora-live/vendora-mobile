class AppConfig {
  static const String baseUrl = String.fromEnvironment(
    'BASE_URL',
    defaultValue: 'http://localhost:8080',
  );

  /// Set via `--dart-define=STRIPE_KEY=pk_test_...` (no default on purpose).
  static const String stripePublishableKey = String.fromEnvironment(
    'STRIPE_KEY',
  );

  static bool shouldInitStripe({required String key, required bool isMobile}) =>
      isMobile && key.isNotEmpty;
}
