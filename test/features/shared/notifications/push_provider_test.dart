import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vendora_mobile/core/models/auth_response.dart';
import 'package:vendora_mobile/core/push/push_gateway.dart';
import 'package:vendora_mobile/core/services/auth_service.dart';
import 'package:vendora_mobile/core/services/notification_service.dart';
import 'package:vendora_mobile/features/shared/notifications/push_provider.dart';
import 'package:vendora_mobile/features/shared/providers/auth_provider.dart';

import '../../../support/fake_push_gateway.dart';
import '../../../support/signed_in.dart';
import 'notification_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakePushGateway firebase;
  late MockNotificationService service;
  late ProviderContainer c;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    firebase = FakePushGateway();
    service = MockNotificationService();
    when(() => service.registerPhone(any(), any())).thenAnswer((_) async {});
    when(() => service.unregisterPhone(any())).thenAnswer((_) async {});
  });

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 20));

  Future<PushNotifier> start({bool push = true}) async {
    c = ProviderContainer(
      overrides: [
        ...signedInOverrides(),
        notificationServiceProvider.overrideWithValue(service),
        if (push) pushGatewayProvider.overrideWithValue(firebase),
      ],
    );
    addTearDown(c.dispose);
    final auth = c.read(authServiceProvider);
    when(auth.logout).thenAnswer((_) async {});
    when(() => auth.login(any(), any())).thenAnswer(
      (_) async => AuthResponse.fromJson({
        'accessToken': 'a',
        'refreshToken': 'r',
        'userId': 2,
        'email': 'x@y.z',
        'role': 'INDIVIDUAL',
      }),
    );
    c.listen(pushProvider, (_, _) {});
    await settle();
    return c.read(pushProvider.notifier);
  }

  test(
    'a signed-in phone is reported once, in the language of the app',
    () async {
      final push = await start();
      push.setLanguage('tr');
      await settle();
      await push.refresh();
      await settle();
      verify(() => service.registerPhone('phone-1', 'en')).called(1);
      verify(() => service.registerPhone('phone-1', 'tr')).called(1);
      expect(firebase.asked, 0, reason: 'nobody is asked at the start');
    },
  );

  test('without a user the phone is not even known to Firebase', () async {
    await start();
    c.read(authProvider.notifier).clearSession();
    clearInteractions(service);
    firebase.isRegistered = false;
    await c.read(pushProvider.notifier).refresh();
    await settle();
    expect(firebase.isRegistered, isFalse);
    verifyNever(() => service.registerPhone(any(), any()));
  });

  test(
    'signing out takes the phone back while the session still works',
    () async {
      await start();
      final auth = c.read(authServiceProvider);
      await c.read(authProvider.notifier).logout();
      await settle();
      verifyInOrder([() => service.unregisterPhone('phone-1'), auth.logout]);
      expect(firebase.isRegistered, isFalse);

      await c.read(authProvider.notifier).login('x@y.z', 'p');
      await settle();
      expect(firebase.isRegistered, isTrue);
      verify(() => service.registerPhone('phone-1', 'en')).called(2);
    },
  );

  test('signing out works without a network', () async {
    await start();
    firebase.offline = true;
    when(() => service.unregisterPhone(any())).thenThrow(StateError('offline'));
    await c.read(authProvider.notifier).logout();
    expect(c.read(authProvider), isNull);
  });

  test(
    'a phone that was offline is reported when the app comes back',
    () async {
      when(
        () => service.registerPhone(any(), any()),
      ).thenAnswer((_) async => throw StateError('offline'));
      final push = await start();
      when(() => service.registerPhone(any(), any())).thenAnswer((_) async {});
      clearInteractions(service);
      await push.refresh();
      await settle();
      verify(() => service.registerPhone('phone-1', 'en')).called(1);
    },
  );

  test('asks after an order, and never again after a no', () async {
    final push = await start();
    expect(c.read(pushProvider).isOn, isFalse);
    firebase.answer = false;
    await push.askAfterOrder();
    await push.askAfterOrder();
    expect(firebase.asked, 1);
    expect(c.read(pushProvider).isOn, isFalse);
  });

  test(
    'switched off: silent, remembered, and not asked after an order',
    () async {
      final push = await start();
      await push.askAfterOrder();
      expect(c.read(pushProvider).isOn, isTrue);

      expect(await push.setWanted(false), isTrue);
      await settle();
      verify(() => service.unregisterPhone('phone-1')).called(1);
      expect(firebase.isRegistered, isFalse);
      expect(c.read(pushProvider).isOn, isFalse);

      clearInteractions(service);
      firebase
        ..current = PushPermission.notAsked
        ..asked = 0;
      final again = await start();
      await again.askAfterOrder();
      expect(firebase.isRegistered, isFalse);
      expect(firebase.asked, 0);
      verifyNever(() => service.registerPhone(any(), any()));

      expect(await again.setWanted(true), isTrue);
      await settle();
      verify(() => service.registerPhone('phone-1', 'en')).called(1);
    },
  );

  test('switching on while Android forbids it says so', () async {
    final push = await start();
    firebase.answer = false;
    expect(await push.setWanted(true), isFalse);
    expect(c.read(pushProvider).isOn, isFalse);
    // Allowed in the phone's settings meanwhile.
    firebase.current = PushPermission.granted;
    await push.refresh();
    expect(c.read(pushProvider).isOn, isTrue);
  });

  test('where push does not exist nothing happens', () async {
    final push = await start(push: false);
    push.setLanguage('tr');
    await push.askAfterOrder();
    await c.read(authProvider.notifier).logout();
    expect(c.read(pushProvider).available, isFalse);
    verifyZeroInteractions(service);
  });
}
