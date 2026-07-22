class AppConfig {
  static const String baseUrl = String.fromEnvironment(
    'BASE_URL',
    defaultValue: 'http://localhost:8080',
  );

  static const String stripePublishableKey = String.fromEnvironment(
    'STRIPE_KEY',
    defaultValue: 'pk_test_51RwNu2Fb4k0ylrfZD8RClOru16KqnDUWOhfzH8kEYGk58SeP1sRWxuFSnyoP8l8N3XVzIp1cwSkZDqtCR3HhelAo00gcubXRCs',
  );
}
