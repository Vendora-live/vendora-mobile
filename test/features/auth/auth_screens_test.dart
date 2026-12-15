import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/auth/token_storage.dart';
import 'package:vendora_mobile/core/models/auth_response.dart';
import 'package:vendora_mobile/core/services/auth_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/features/auth/login_screen.dart';
import 'package:vendora_mobile/features/auth/register_screen.dart';
import 'package:vendora_mobile/features/shared/widgets/app_button.dart';
import 'package:vendora_mobile/features/shared/widgets/app_text_field.dart';

import '../../support/fake_token_storage.dart';

class MockAuthService extends Mock implements AuthService {}

Widget _app(Widget screen, MockAuthService auth) => ProviderScope(
  overrides: [
    authServiceProvider.overrideWithValue(auth),
    tokenStorageProvider.overrideWithValue(FakeTokenStorage()),
  ],
  child: MaterialApp.router(
    theme: AppTheme.light,
    routerConfig: GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => screen),
        GoRoute(
          path: '/individual/home',
          builder: (_, _) => const Text('HOME'),
        ),
        GoRoute(path: '/login', builder: (_, _) => const Text('LOGIN')),
      ],
    ),
  ),
);

DioException _status(int code) => DioException(
  requestOptions: RequestOptions(path: '/x'),
  type: DioExceptionType.badResponse,
  response: Response(
    requestOptions: RequestOptions(path: '/x'),
    statusCode: code,
  ),
);

void main() {
  late MockAuthService auth;
  setUp(() => auth = MockAuthService());

  Finder fieldWith(String label) => find.widgetWithText(AppTextField, label);

  group('LoginScreen', () {
    testWidgets('uses labelled AppTextFields and an expanded AppButton', (
      t,
    ) async {
      await t.pumpWidget(_app(const LoginScreen(), auth));
      await t.pump();
      expect(find.byType(AppTextField), findsNWidgets(2));
      expect(find.byType(AppButton), findsWidgets);
      expect(find.byType(Image), findsWidgets); // logo
    });

    testWidgets('empty submit shows errors under the fields', (t) async {
      await t.pumpWidget(_app(const LoginScreen(), auth));
      await t.tap(find.widgetWithText(AppButton, 'auth.loginButton'));
      await t.pump();
      expect(find.text('auth.emailRequired'), findsOneWidget);
      expect(find.text('auth.passwordRequired'), findsOneWidget);
      verifyNever(() => auth.login(any(), any()));
    });

    testWidgets('server error shows the errors.* key, never the raw error', (
      t,
    ) async {
      when(() => auth.login(any(), any())).thenThrow(_status(500));
      await t.pumpWidget(_app(const LoginScreen(), auth));
      await t.enterText(find.byType(TextField).at(0), 'a@b.c');
      await t.enterText(find.byType(TextField).at(1), 'secret1');
      await t.tap(find.widgetWithText(AppButton, 'auth.loginButton'));
      await t.pumpAndSettle();
      expect(find.text('errors.server'), findsOneWidget);
      expect(find.textContaining('DioException'), findsNothing);
    });

    testWidgets('a raw thrown string maps to errors.unknown', (t) async {
      when(
        () => auth.login(any(), any()),
      ).thenThrow('Bağlantı hatası (x)\nURL: http://secret');
      await t.pumpWidget(_app(const LoginScreen(), auth));
      await t.enterText(find.byType(TextField).at(0), 'a@b.c');
      await t.enterText(find.byType(TextField).at(1), 'secret1');
      await t.tap(find.widgetWithText(AppButton, 'auth.loginButton'));
      await t.pumpAndSettle();
      expect(find.text('errors.unknown'), findsOneWidget);
      expect(find.textContaining('URL'), findsNothing);
    });

    testWidgets('successful login goes to the Explore home', (t) async {
      when(
        () => auth.login(any(), any()),
      ).thenAnswer((_) async => AuthResponse(requiresTwoFactor: false));
      await t.pumpWidget(_app(const LoginScreen(), auth));
      await t.enterText(find.byType(TextField).at(0), 'a@b.c');
      await t.enterText(find.byType(TextField).at(1), 'secret1');
      await t.tap(find.widgetWithText(AppButton, 'auth.loginButton'));
      await t.pumpAndSettle();
      expect(find.text('HOME'), findsOneWidget);
    });

    testWidgets('2FA response switches to the TOTP step', (t) async {
      when(() => auth.login(any(), any())).thenAnswer(
        (_) async =>
            AuthResponse(requiresTwoFactor: true, twoFactorPendingToken: 'p'),
      );
      await t.pumpWidget(_app(const LoginScreen(), auth));
      await t.enterText(find.byType(TextField).at(0), 'a@b.c');
      await t.enterText(find.byType(TextField).at(1), 'secret1');
      await t.tap(find.widgetWithText(AppButton, 'auth.loginButton'));
      await t.pumpAndSettle();
      expect(find.text('auth.totp.verify'), findsWidgets);
      expect(fieldWith('auth.totp.code'), findsOneWidget);
    });
  });

  group('LoginScreen TOTP step', () {
    Future<void> toTotpStep(WidgetTester t) async {
      when(() => auth.login(any(), any())).thenAnswer(
        (_) async =>
            AuthResponse(requiresTwoFactor: true, twoFactorPendingToken: 'p'),
      );
      await t.pumpWidget(_app(const LoginScreen(), auth));
      await t.enterText(find.byType(TextField).at(0), 'a@b.c');
      await t.enterText(find.byType(TextField).at(1), 'secret1');
      await t.tap(find.widgetWithText(AppButton, 'auth.loginButton'));
      await t.pumpAndSettle();
    }

    testWidgets('accepts and submits a recovery code', (t) async {
      when(() => auth.verifyTotp(any(), any())).thenAnswer(
        (_) async =>
            AuthResponse(userId: 1, email: 'a@b.c', role: 'INDIVIDUAL'),
      );
      await toTotpStep(t);
      expect(find.text('auth.totp.recoveryHint'), findsOneWidget);
      final field = t.widget<TextField>(find.byType(TextField));
      expect(field.keyboardType, TextInputType.text);
      expect(field.inputFormatters, anyOf(isNull, isEmpty));

      await t.enterText(find.byType(TextField), 'abcd-efgh');
      await t.tap(find.widgetWithText(AppButton, 'auth.totp.verify'));
      await t.pumpAndSettle();

      verify(() => auth.verifyTotp('p', 'abcd-efgh')).called(1);
      expect(find.text('auth.totp.invalidCode'), findsNothing);
    });

    testWidgets('an empty code is rejected without a request', (t) async {
      await toTotpStep(t);
      await t.tap(find.widgetWithText(AppButton, 'auth.totp.verify'));
      await t.pump();
      expect(find.text('auth.totp.invalidCode'), findsOneWidget);
      verifyNever(() => auth.verifyTotp(any(), any()));
    });
  });

  group('RegisterScreen', () {
    testWidgets('validation errors show under fields; no service call', (
      t,
    ) async {
      await t.pumpWidget(_app(const RegisterScreen(), auth));
      await t.ensureVisible(
        find.widgetWithText(AppButton, 'auth.registerButton'),
      );
      await t.tap(find.widgetWithText(AppButton, 'auth.registerButton'));
      await t.pump();
      expect(find.text('auth.required'), findsWidgets);
      verifyNever(
        () => auth.register(
          email: any(named: 'email'),
          firstName: any(named: 'firstName'),
          lastName: any(named: 'lastName'),
          password: any(named: 'password'),
        ),
      );
    });

    testWidgets('API error is mapped, not printed raw', (t) async {
      when(
        () => auth.register(
          email: any(named: 'email'),
          firstName: any(named: 'firstName'),
          lastName: any(named: 'lastName'),
          password: any(named: 'password'),
          age: any(named: 'age'),
          city: any(named: 'city'),
          state: any(named: 'state'),
          country: any(named: 'country'),
        ),
      ).thenThrow(_status(500));
      await t.pumpWidget(_app(const RegisterScreen(), auth));
      final fields = find.byType(TextField);
      await t.enterText(fields.at(0), 'a@b.c');
      await t.enterText(fields.at(1), 'Ada');
      await t.enterText(fields.at(2), 'Lovelace');
      await t.enterText(fields.at(3), 'secret1');
      await t.enterText(fields.at(4), 'secret1');
      await t.ensureVisible(
        find.widgetWithText(AppButton, 'auth.registerButton'),
      );
      await t.tap(find.widgetWithText(AppButton, 'auth.registerButton'));
      await t.pumpAndSettle();
      expect(find.text('errors.server'), findsOneWidget);
    });

    testWidgets('sends firstName and lastName to the service', (t) async {
      when(
        () => auth.register(
          email: any(named: 'email'),
          firstName: any(named: 'firstName'),
          lastName: any(named: 'lastName'),
          password: any(named: 'password'),
          age: any(named: 'age'),
          city: any(named: 'city'),
          state: any(named: 'state'),
          country: any(named: 'country'),
        ),
      ).thenAnswer((_) async {});
      await t.pumpWidget(_app(const RegisterScreen(), auth));
      final fields = find.byType(TextField);
      await t.enterText(fields.at(0), 'a@b.c');
      await t.enterText(fields.at(1), ' Ada ');
      await t.enterText(fields.at(2), 'Lovelace');
      await t.enterText(fields.at(3), 'secret1');
      await t.enterText(fields.at(4), 'secret1');
      await t.ensureVisible(
        find.widgetWithText(AppButton, 'auth.registerButton'),
      );
      await t.tap(find.widgetWithText(AppButton, 'auth.registerButton'));
      await t.pump();
      verify(
        () => auth.register(
          email: 'a@b.c',
          firstName: 'Ada',
          lastName: 'Lovelace',
          password: 'secret1',
          age: null,
          city: null,
          state: null,
          country: null,
        ),
      ).called(1);
    });

    testWidgets('an empty first name blocks submit with a field error', (
      t,
    ) async {
      await t.pumpWidget(_app(const RegisterScreen(), auth));
      final fields = find.byType(TextField);
      await t.enterText(fields.at(0), 'a@b.c');
      await t.enterText(fields.at(2), 'Lovelace');
      await t.enterText(fields.at(3), 'secret1');
      await t.enterText(fields.at(4), 'secret1');
      await t.ensureVisible(
        find.widgetWithText(AppButton, 'auth.registerButton'),
      );
      await t.tap(find.widgetWithText(AppButton, 'auth.registerButton'));
      await t.pump();
      expect(find.text('auth.required'), findsOneWidget);
      verifyNever(
        () => auth.register(
          email: any(named: 'email'),
          firstName: any(named: 'firstName'),
          lastName: any(named: 'lastName'),
          password: any(named: 'password'),
        ),
      );
    });

    testWidgets('a name over 50 characters is rejected', (t) async {
      await t.pumpWidget(_app(const RegisterScreen(), auth));
      final fields = find.byType(TextField);
      await t.enterText(fields.at(0), 'a@b.c');
      await t.enterText(fields.at(1), 'A' * 51);
      await t.enterText(fields.at(2), 'Lovelace');
      await t.enterText(fields.at(3), 'secret1');
      await t.enterText(fields.at(4), 'secret1');
      await t.ensureVisible(
        find.widgetWithText(AppButton, 'auth.registerButton'),
      );
      await t.tap(find.widgetWithText(AppButton, 'auth.registerButton'));
      await t.pump();
      expect(find.text('auth.nameTooLong'), findsOneWidget);
    });
  });
}
