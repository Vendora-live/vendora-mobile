import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/auth/google_auth_gateway.dart';
import 'package:vendora_mobile/core/auth/token_storage.dart';
import 'package:vendora_mobile/core/models/auth_response.dart';
import 'package:vendora_mobile/core/services/auth_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/features/auth/login_screen.dart';
import 'package:vendora_mobile/features/auth/register_screen.dart';

import '../../support/fake_token_storage.dart';

class _MockAuthService extends Mock implements AuthService {}

class _FakeGateway implements GoogleAuthGateway {
  _FakeGateway(this.token);
  final String? token;
  int calls = 0;
  @override
  Future<String?> signInAndGetIdToken() async {
    calls++;
    return token;
  }
}

const _google = 'auth.continueWithGoogle';

void main() {
  late _MockAuthService auth;
  setUp(() => auth = _MockAuthService());

  Widget app(
    Widget screen,
    GoogleAuthGateway gateway, {
    bool enabled = true,
    ThemeData? theme,
  }) => ProviderScope(
    overrides: [
      authServiceProvider.overrideWithValue(auth),
      tokenStorageProvider.overrideWithValue(FakeTokenStorage()),
      googleAuthGatewayProvider.overrideWithValue(gateway),
      googleSignInEnabledProvider.overrideWithValue(enabled),
    ],
    child: MaterialApp.router(
      theme: theme ?? AppTheme.light,
      routerConfig: GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => screen),
          GoRoute(
            path: '/individual/home',
            builder: (_, _) => const Text('HOME'),
          ),
          GoRoute(
            path: '/login',
            builder: (_, state) =>
                LoginScreen(initialPendingToken: state.extra as String?),
          ),
        ],
      ),
    ),
  );

  Finder googleButton() => find.text(_google);

  testWidgets('the button is hidden when Google is not configured', (t) async {
    await t.pumpWidget(
      app(const LoginScreen(), _FakeGateway('t'), enabled: false),
    );
    await t.pump();
    expect(googleButton(), findsNothing);
  });

  testWidgets('success signs in and goes home', (t) async {
    when(() => auth.loginWithGoogle('id-1')).thenAnswer(
      (_) async => AuthResponse(userId: 1, email: 'g@b.c', role: 'INDIVIDUAL'),
    );
    await t.pumpWidget(app(const LoginScreen(), _FakeGateway('id-1')));
    await t.ensureVisible(googleButton());
    await t.tap(googleButton());
    await t.pumpAndSettle();
    expect(find.text('HOME'), findsOneWidget);
    verify(() => auth.loginWithGoogle('id-1')).called(1);
  });

  testWidgets('requiresTwoFactor shows the TOTP step and then completes', (
    t,
  ) async {
    when(() => auth.loginWithGoogle(any())).thenAnswer(
      (_) async =>
          AuthResponse(requiresTwoFactor: true, twoFactorPendingToken: 'pend'),
    );
    when(() => auth.verifyTotp('pend', '123456')).thenAnswer(
      (_) async => AuthResponse(userId: 1, email: 'g@b.c', role: 'INDIVIDUAL'),
    );
    await t.pumpWidget(app(const LoginScreen(), _FakeGateway('id-1')));
    await t.ensureVisible(googleButton());
    await t.tap(googleButton());
    await t.pumpAndSettle();
    expect(find.text('auth.totp.verify'), findsWidgets);

    await t.enterText(find.byType(TextField), '123456');
    await t.tap(find.text('auth.totp.verify').last);
    await t.pumpAndSettle();
    expect(find.text('HOME'), findsOneWidget);
  });

  testWidgets('user cancel: no request, no error', (t) async {
    final gateway = _FakeGateway(null);
    await t.pumpWidget(app(const LoginScreen(), gateway));
    await t.ensureVisible(googleButton());
    await t.tap(googleButton());
    await t.pumpAndSettle();
    expect(gateway.calls, 1);
    verifyNever(() => auth.loginWithGoogle(any()));
    expect(find.text('errors.unknown'), findsNothing);
    expect(find.text('HOME'), findsNothing);
  });

  testWidgets('backend 400 shows the translated error text', (t) async {
    when(() => auth.loginWithGoogle(any())).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/x'),
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: RequestOptions(path: '/x'),
          statusCode: 400,
          data: {
            'status': 400,
            'exception': {
              'message': 'Google token invalid',
              'errorKey': 'GOOGLE_TOKEN_INVALID',
            },
          },
        ),
      ),
    );
    await t.pumpWidget(app(const LoginScreen(), _FakeGateway('bad')));
    await t.ensureVisible(googleButton());
    await t.tap(googleButton());
    await t.pumpAndSettle();
    // No translations in unit tests: appExceptionText falls back to the message.
    expect(find.text('Google token invalid'), findsOneWidget);
  });

  testWidgets('register screen: success goes home', (t) async {
    when(() => auth.loginWithGoogle(any())).thenAnswer(
      (_) async => AuthResponse(userId: 1, email: 'g@b.c', role: 'INDIVIDUAL'),
    );
    await t.pumpWidget(app(const RegisterScreen(), _FakeGateway('id-1')));
    await t.ensureVisible(googleButton());
    await t.tap(googleButton());
    await t.pumpAndSettle();
    expect(find.text('HOME'), findsOneWidget);
  });

  testWidgets(
    'register screen: 2FA hands the pending token to the login TOTP step',
    (t) async {
      when(() => auth.loginWithGoogle(any())).thenAnswer(
        (_) async => AuthResponse(
          requiresTwoFactor: true,
          twoFactorPendingToken: 'pend',
        ),
      );
      await t.pumpWidget(app(const RegisterScreen(), _FakeGateway('id-1')));
      await t.ensureVisible(googleButton());
      await t.tap(googleButton());
      await t.pumpAndSettle();
      expect(find.text('auth.totp.verify'), findsWidgets);
    },
  );

  for (final dark in [false, true]) {
    testWidgets('renders in ${dark ? 'dark' : 'light'} theme', (t) async {
      await t.pumpWidget(
        app(
          const LoginScreen(),
          _FakeGateway('t'),
          theme: dark ? AppTheme.dark : AppTheme.light,
        ),
      );
      await t.pump();
      expect(googleButton(), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
