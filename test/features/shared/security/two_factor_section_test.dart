import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/two_factor.dart';
import 'package:vendora_mobile/core/services/two_factor_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/core/theme/seller_theme.dart';
import 'package:vendora_mobile/features/shared/security/two_factor_section.dart';

class _MockService extends Mock implements TwoFactorService {}

// 1x1 transparent PNG.
const _png =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==';

final _codes = [for (var i = 0; i < 10; i++) 'code$i-abcd'];

DioException _badCode() => DioException(
  requestOptions: RequestOptions(path: '/x'),
  type: DioExceptionType.badResponse,
  response: Response(
    requestOptions: RequestOptions(path: '/x'),
    statusCode: 400,
    data: {
      'exception': {
        'errorKey': 'TWO_FACTOR_INVALID_CODE',
        'message': 'That code is wrong',
      },
    },
  ),
);

void main() {
  late _MockService service;
  String? copied;

  setUp(() {
    service = _MockService();
    copied = null;
  });

  setUpAll(() => TestWidgetsFlutterBinding.ensureInitialized());

  void mockClipboard(WidgetTester t) {
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
  }

  Future<void> pump(
    WidgetTester t, {
    ThemeData? theme,
    ThemeData? dark,
    ThemeMode mode = ThemeMode.light,
  }) async {
    mockClipboard(t);
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      ProviderScope(
        overrides: [twoFactorServiceProvider.overrideWithValue(service)],
        child: MaterialApp(
          theme: theme ?? AppTheme.light,
          darkTheme: dark ?? AppTheme.dark,
          themeMode: mode,
          home: const Scaffold(
            body: SingleChildScrollView(child: TwoFactorSection()),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  void statusOff() => when(
    () => service.status(),
  ).thenAnswer((_) async => const TwoFactorStatus(enabled: false));
  void statusOn([int left = 7]) => when(() => service.status()).thenAnswer(
    (_) async => TwoFactorStatus(enabled: true, recoveryCodesLeft: left),
  );
  const setup = TwoFactorSetup(
    qrImageUrl: 'data:image/png;base64,$_png',
    secret: 'JBSWY3DPEHPK3PXP',
  );

  testWidgets('off -> setup (QR + copy key) -> enable -> codes sheet', (
    t,
  ) async {
    statusOff();
    when(() => service.setup()).thenAnswer((_) async => setup);
    when(() => service.enable('123456')).thenAnswer((_) async => _codes);
    await pump(t);

    expect(find.byKey(const Key('twofa.turnOn')), findsOneWidget);
    await t.tap(find.byKey(const Key('twofa.turnOn')));
    await t.pumpAndSettle();

    expect(find.byKey(const Key('twofa.qr')), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    expect(find.text('twofa.samePhoneNote'), findsOneWidget);

    await t.tap(find.byKey(const Key('twofa.copyKey')));
    await t.pump();
    expect(copied, 'JBSWY3DPEHPK3PXP');
    expect(find.text('twofa.keyCopied'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing); // hidden behind the sheet

    // The sheet's confirm button stays until a code is entered.
    await t.enterText(find.byKey(const Key('twofa.code')), '123456');
    await t.tap(find.byKey(const Key('twofa.confirm')));
    await t.pumpAndSettle();

    verify(() => service.enable('123456')).called(1);
    expect(find.text('twofa.saveNow'), findsOneWidget);
    for (final c in _codes) {
      expect(find.text(c), findsOneWidget);
    }

    await t.tap(find.byKey(const Key('twofa.copyAll')));
    await t.pump();
    expect(copied, _codes.join('\n'));
    expect(find.text('twofa.codesCopied'), findsOneWidget);

    await t.tap(find.byKey(const Key('twofa.done')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('twofa.turnOff')), findsOneWidget);
    expect(find.text('10'), findsOneWidget);
  });

  testWidgets('on state shows how many recovery codes are left', (t) async {
    statusOn(7);
    await pump(t);
    expect(find.byKey(const Key('twofa.leftCount')), findsOneWidget);
    expect(find.text('7'), findsOneWidget);
    expect(find.byKey(const Key('twofa.regenerate')), findsOneWidget);
    expect(find.byKey(const Key('twofa.turnOn')), findsNothing);
  });

  testWidgets('turn off asks for a code and posts it', (t) async {
    statusOn();
    when(() => service.disable('abcd-efgh')).thenAnswer((_) async {});
    await pump(t);

    await t.tap(find.byKey(const Key('twofa.turnOff')));
    await t.pumpAndSettle();
    // A recovery code is accepted, so no digits-only restriction.
    await t.enterText(find.byKey(const Key('twofa.code')), 'abcd-efgh');
    await t.tap(find.byKey(const Key('twofa.confirm')));
    await t.pumpAndSettle();

    verify(() => service.disable('abcd-efgh')).called(1);
    expect(find.byKey(const Key('twofa.turnOn')), findsOneWidget);
  });

  testWidgets('new recovery codes asks for a code and shows the new set', (
    t,
  ) async {
    statusOn();
    when(() => service.regenerate('123456')).thenAnswer((_) async => _codes);
    await pump(t);

    await t.tap(find.byKey(const Key('twofa.regenerate')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('twofa.code')), '123456');
    await t.tap(find.byKey(const Key('twofa.confirm')));
    await t.pumpAndSettle();

    verify(() => service.regenerate('123456')).called(1);
    expect(find.text(_codes.first), findsOneWidget);
  });

  testWidgets('regenerate asks for an authenticator code only', (t) async {
    statusOn();
    await pump(t);
    await t.tap(find.byKey(const Key('twofa.regenerate')));
    await t.pumpAndSettle();
    expect(find.text('twofa.regeneratePrompt'), findsOneWidget);
    expect(find.text('twofa.turnOffBody'), findsNothing);
  });

  testWidgets('turn off still shows the code-or-recovery prompt', (t) async {
    statusOn();
    await pump(t);
    await t.tap(find.byKey(const Key('twofa.turnOff')));
    await t.pumpAndSettle();
    expect(find.text('twofa.turnOffBody'), findsOneWidget);
    expect(find.text('twofa.regeneratePrompt'), findsNothing);
  });

  testWidgets('a wrong code shows the error text and keeps the sheet', (
    t,
  ) async {
    statusOn();
    when(() => service.disable('000000')).thenThrow(_badCode());
    await pump(t);

    await t.tap(find.byKey(const Key('twofa.turnOff')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('twofa.code')), '000000');
    await t.tap(find.byKey(const Key('twofa.confirm')));
    await t.pumpAndSettle();

    expect(find.text('That code is wrong'), findsOneWidget);
    expect(find.byKey(const Key('twofa.code')), findsOneWidget);
  });

  testWidgets('empty code is not submitted', (t) async {
    statusOn();
    await pump(t);
    await t.tap(find.byKey(const Key('twofa.turnOff')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('twofa.confirm')));
    await t.pumpAndSettle();
    verifyNever(() => service.disable(any()));
    expect(find.text('twofa.codeRequired'), findsOneWidget);
  });

  testWidgets('status load error shows a retry that reloads', (t) async {
    when(() => service.status()).thenThrow(_badCode());
    await pump(t);
    expect(find.text('That code is wrong'), findsOneWidget);

    statusOff();
    await t.tap(find.byKey(const Key('twofa.retry')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('twofa.turnOn')), findsOneWidget);
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('renders under ${mode.name} theme and seller theme', (t) async {
      statusOn();
      await pump(
        t,
        theme: sellerTheme(AppTheme.light),
        dark: sellerTheme(AppTheme.dark),
        mode: mode,
      );
      expect(find.byKey(const Key('twofa.turnOff')), findsOneWidget);
      await t.tap(find.byKey(const Key('twofa.regenerate')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('twofa.code')), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
