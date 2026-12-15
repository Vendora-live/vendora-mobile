import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/auth/token_storage.dart';
import 'package:vendora_mobile/core/services/auth_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/features/auth/check_inbox_screen.dart';
import 'package:vendora_mobile/features/auth/login_screen.dart';
import 'package:vendora_mobile/features/auth/register_screen.dart';
import 'package:vendora_mobile/features/auth/reset_password_screen.dart';
import 'package:vendora_mobile/features/auth/verify_email_screen.dart';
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
        GoRoute(path: '/login', builder: (_, _) => const Text('LOGIN')),
        GoRoute(
          path: '/forgot-password',
          builder: (_, _) => const Text('FORGOT'),
        ),
        GoRoute(
          path: '/check-inbox',
          builder: (_, s) => Text('INBOX ${s.uri.queryParameters['email']}'),
        ),
      ],
    ),
  ),
);

DioException _bad(int code, [String? key]) => DioException(
  requestOptions: RequestOptions(path: '/x'),
  type: DioExceptionType.badResponse,
  response: Response(
    requestOptions: RequestOptions(path: '/x'),
    statusCode: code,
    data: {
      'status': code,
      'exception': {'message': 'm', 'errorKey': ?key},
    },
  ),
);

AppButton _button(WidgetTester t, String label) =>
    t.widget<AppButton>(find.widgetWithText(AppButton, label));

void main() {
  late MockAuthService auth;
  setUp(() => auth = MockAuthService());

  group('CheckInboxScreen', () {
    testWidgets('shows the email and starts with resend on cooldown', (
      t,
    ) async {
      await t.pumpWidget(_app(const CheckInboxScreen(email: 'a@b.com'), auth));
      expect(find.text('a@b.com'), findsOneWidget);
      expect(find.text('authLinks.inboxTitle'), findsOneWidget);
      expect(_button(t, 'authLinks.resendIn').onPressed, isNull);
      // let the timer run out so no pending timers remain
      await t.pump(const Duration(seconds: 61));
      expect(_button(t, 'authLinks.resend').onPressed, isNotNull);
    });

    testWidgets('resend after cooldown calls the service, then cools down', (
      t,
    ) async {
      when(() => auth.resendVerification(any())).thenAnswer((_) async {});
      await t.pumpWidget(_app(const CheckInboxScreen(email: 'a@b.com'), auth));
      await t.pump(const Duration(seconds: 61));
      await t.tap(find.widgetWithText(AppButton, 'authLinks.resend'));
      await t.pump();
      verify(() => auth.resendVerification('a@b.com')).called(1);
      expect(find.text('authLinks.resendSent'), findsOneWidget);
      expect(_button(t, 'authLinks.resendIn').onPressed, isNull);
      await t.pump(const Duration(seconds: 61));
    });

    testWidgets('429 shows the too-many-requests message', (t) async {
      when(() => auth.resendVerification(any())).thenThrow(_bad(429));
      await t.pumpWidget(_app(const CheckInboxScreen(email: 'a@b.com'), auth));
      await t.pump(const Duration(seconds: 61));
      await t.tap(find.widgetWithText(AppButton, 'authLinks.resend'));
      await t.pump();
      expect(find.text('authLinks.tooManyRequests'), findsOneWidget);
    });

    testWidgets('back to login goes to /login', (t) async {
      await t.pumpWidget(_app(const CheckInboxScreen(email: 'a@b.com'), auth));
      await t.tap(find.widgetWithText(AppButton, 'auth.backToLogin'));
      await t.pumpAndSettle(const Duration(seconds: 61));
      expect(find.text('LOGIN'), findsOneWidget);
    });
  });

  group('VerifyEmailScreen', () {
    testWidgets('missing token shows the missing state, no API call', (
      t,
    ) async {
      await t.pumpWidget(_app(const VerifyEmailScreen(token: null), auth));
      await t.pump();
      expect(find.text('authLinks.verifyMissingTitle'), findsOneWidget);
      verifyNever(() => auth.verifyEmail(any()));
    });

    testWidgets('shows a spinner while verifying', (t) async {
      when(
        () => auth.verifyEmail(any()),
      ).thenAnswer((_) => Future.delayed(const Duration(seconds: 1)));
      await t.pumpWidget(_app(const VerifyEmailScreen(token: 'tok'), auth));
      await t.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('authLinks.verifying'), findsOneWidget);
      await t.pump(const Duration(seconds: 2));
    });

    testWidgets('success shows the verified state and goes to login', (
      t,
    ) async {
      when(() => auth.verifyEmail('tok')).thenAnswer((_) async {});
      await t.pumpWidget(_app(const VerifyEmailScreen(token: 'tok'), auth));
      await t.pumpAndSettle();
      expect(find.text('authLinks.verifySuccessTitle'), findsOneWidget);
      await t.tap(find.widgetWithText(AppButton, 'auth.loginButton'));
      await t.pumpAndSettle();
      expect(find.text('LOGIN'), findsOneWidget);
    });

    testWidgets('expired token shows resend form that sends the typed email', (
      t,
    ) async {
      when(
        () => auth.verifyEmail(any()),
      ).thenThrow(_bad(400, 'TOKEN_HAS_EXPIRED'));
      when(() => auth.resendVerification(any())).thenAnswer((_) async {});
      await t.pumpWidget(_app(const VerifyEmailScreen(token: 'old'), auth));
      await t.pumpAndSettle();
      expect(find.text('authLinks.verifyExpiredTitle'), findsOneWidget);
      expect(
        _button(t, 'authLinks.resendNewLink').onPressed,
        isNull,
      ); // no email yet
      await t.enterText(find.byType(TextField), 'a@b.com');
      await t.pump();
      await t.tap(find.widgetWithText(AppButton, 'authLinks.resendNewLink'));
      await t.pump();
      verify(() => auth.resendVerification('a@b.com')).called(1);
      await t.pump(const Duration(seconds: 61));
    });

    testWidgets('network failure offers retry, not the expired state', (
      t,
    ) async {
      when(() => auth.verifyEmail(any())).thenThrow(_bad(500));
      await t.pumpWidget(_app(const VerifyEmailScreen(token: 'tok'), auth));
      await t.pumpAndSettle();
      expect(find.text('errors.server'), findsOneWidget);
      expect(find.text('authLinks.verifyExpiredTitle'), findsNothing);
      expect(find.widgetWithText(AppButton, 'common.retry'), findsOneWidget);
    });
  });

  group('ResetPasswordScreen', () {
    Future<void> fill(WidgetTester t, String pw, String confirm) async {
      final f = find.byType(TextField);
      await t.enterText(f.at(0), pw);
      await t.enterText(f.at(1), confirm);
    }

    testWidgets('missing token shows missing state with forgot link', (
      t,
    ) async {
      await t.pumpWidget(_app(const ResetPasswordScreen(token: null), auth));
      expect(find.text('authLinks.resetMissingTitle'), findsOneWidget);
      expect(find.byType(AppTextField), findsNothing);
      await t.tap(find.widgetWithText(AppButton, 'authLinks.requestNewLink'));
      await t.pumpAndSettle();
      expect(find.text('FORGOT'), findsOneWidget);
    });

    testWidgets('short password and mismatch show field errors, no call', (
      t,
    ) async {
      await t.pumpWidget(_app(const ResetPasswordScreen(token: 'tok'), auth));
      await fill(t, '123', '124');
      await t.tap(find.widgetWithText(AppButton, 'authLinks.resetSubmit'));
      await t.pump();
      expect(find.text('auth.passwordTooShort'), findsOneWidget);
      expect(find.text('auth.passwordMismatch'), findsOneWidget);
      verifyNever(() => auth.resetPassword(any(), any()));
    });

    testWidgets('submit calls the service then shows success + login', (
      t,
    ) async {
      when(() => auth.resetPassword(any(), any())).thenAnswer((_) async {});
      await t.pumpWidget(_app(const ResetPasswordScreen(token: 'tok'), auth));
      await fill(t, 'secret1', 'secret1');
      await t.tap(find.widgetWithText(AppButton, 'authLinks.resetSubmit'));
      await t.pumpAndSettle();
      verify(() => auth.resetPassword('tok', 'secret1')).called(1);
      expect(find.text('authLinks.resetSuccessTitle'), findsOneWidget);
      await t.tap(find.widgetWithText(AppButton, 'auth.loginButton'));
      await t.pumpAndSettle();
      expect(find.text('LOGIN'), findsOneWidget);
    });

    testWidgets('expired token shows the invalid state with forgot link', (
      t,
    ) async {
      when(
        () => auth.resetPassword(any(), any()),
      ).thenThrow(_bad(400, 'TOKEN_HAS_EXPIRED'));
      await t.pumpWidget(_app(const ResetPasswordScreen(token: 'tok'), auth));
      await fill(t, 'secret1', 'secret1');
      await t.tap(find.widgetWithText(AppButton, 'authLinks.resetSubmit'));
      await t.pumpAndSettle();
      expect(find.text('authLinks.resetInvalidTitle'), findsOneWidget);
      await t.tap(find.widgetWithText(AppButton, 'authLinks.requestNewLink'));
      await t.pumpAndSettle();
      expect(find.text('FORGOT'), findsOneWidget);
    });

    testWidgets('other backend errors stay on the form as a banner', (t) async {
      when(
        () => auth.resetPassword(any(), any()),
      ).thenThrow(_bad(400, 'SAME_PASSWORD'));
      await t.pumpWidget(_app(const ResetPasswordScreen(token: 'tok'), auth));
      await fill(t, 'secret1', 'secret1');
      await t.tap(find.widgetWithText(AppButton, 'authLinks.resetSubmit'));
      await t.pumpAndSettle();
      expect(find.text('m'), findsOneWidget); // backend message fallback
      expect(find.byType(AppTextField), findsNWidgets(2));
    });

    testWidgets('password visibility toggle exists on both fields', (t) async {
      await t.pumpWidget(_app(const ResetPasswordScreen(token: 'tok'), auth));
      expect(find.byTooltip('auth.showPassword'), findsNWidgets(2));
    });
  });

  group('LoginScreen unverified account', () {
    Future<void> submit(WidgetTester t) async {
      await t.enterText(find.byType(TextField).at(0), 'a@b.com');
      await t.enterText(find.byType(TextField).at(1), 'secret1');
      await t.tap(find.widgetWithText(AppButton, 'auth.loginButton'));
      await t.pumpAndSettle();
    }

    testWidgets('ACCOUNT_IS_NOT_VERIFIED shows an inline resend action', (
      t,
    ) async {
      when(
        () => auth.login(any(), any()),
      ).thenThrow(_bad(400, 'ACCOUNT_IS_NOT_VERIFIED'));
      when(() => auth.resendVerification(any())).thenAnswer((_) async {});
      await t.pumpWidget(_app(const LoginScreen(), auth));
      await submit(t);
      expect(find.text('authLinks.unverifiedTitle'), findsOneWidget);
      await t.tap(
        find.widgetWithText(AppButton, 'authLinks.resendVerification'),
      );
      await t.pump();
      verify(() => auth.resendVerification('a@b.com')).called(1);
      expect(find.text('authLinks.resendSent'), findsOneWidget);
      await t.pump(const Duration(seconds: 61));
    });

    testWidgets('other login errors do not show the resend action', (t) async {
      when(() => auth.login(any(), any())).thenThrow(_bad(500));
      await t.pumpWidget(_app(const LoginScreen(), auth));
      await submit(t);
      expect(find.text('authLinks.unverifiedTitle'), findsNothing);
    });
  });

  group('RegisterScreen success', () {
    testWidgets('goes to /check-inbox with the email', (t) async {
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
      final f = find.byType(TextField);
      await t.enterText(f.at(0), 'new@b.com');
      await t.enterText(f.at(1), 'Ada');
      await t.enterText(f.at(2), 'Lovelace');
      await t.enterText(f.at(3), 'secret1');
      await t.enterText(f.at(4), 'secret1');
      await t.ensureVisible(
        find.widgetWithText(AppButton, 'auth.registerButton'),
      );
      await t.tap(find.widgetWithText(AppButton, 'auth.registerButton'));
      await t.pumpAndSettle();
      expect(find.text('INBOX new@b.com'), findsOneWidget);
    });
  });
}
