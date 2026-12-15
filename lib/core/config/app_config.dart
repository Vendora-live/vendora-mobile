class AppConfig {
  static const String baseUrl = String.fromEnvironment(
    'BASE_URL',
    defaultValue: 'http://localhost:8080',
  );

  /// Set via `--dart-define=STRIPE_KEY=pk_test_...` (no default on purpose).
  static const String stripePublishableKey = String.fromEnvironment(
    'STRIPE_KEY',
  );

  /// Web app origin for "Open web panel". Defaults to production; on the
  /// Android emulator use `--dart-define=WEB_URL=http://10.0.2.2:4200`
  /// (the PC's localhost:4200 Angular dev server).
  static const String webUrl = String.fromEnvironment(
    'WEB_URL',
    defaultValue: 'https://vendora.live',
  );

  /// Google **web** OAuth client id (`--dart-define=GOOGLE_SERVER_CLIENT_ID=...`).
  /// Empty hides the "Continue with Google" buttons.
  static const String googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );

  static bool shouldInitStripe({required String key, required bool isMobile}) =>
      isMobile && key.isNotEmpty;
}
