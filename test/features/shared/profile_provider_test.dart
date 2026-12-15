import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/customer_profile.dart';
import 'package:vendora_mobile/core/services/auth_service.dart';
import 'package:vendora_mobile/core/services/profile_service.dart';
import 'package:vendora_mobile/features/shared/providers/auth_provider.dart';
import 'package:vendora_mobile/features/shared/providers/profile_provider.dart';

import '../../support/fake_token_storage.dart';

class _MockProfileService extends Mock implements ProfileService {}

class _MockAuthService extends Mock implements AuthService {}

void main() {
  late _MockProfileService profiles;
  late _MockAuthService auth;
  late FakeTokenStorage storage;

  setUp(() {
    profiles = _MockProfileService();
    auth = _MockAuthService();
    storage = FakeTokenStorage();
    when(() => auth.logout()).thenAnswer((_) async {});
    when(
      () => profiles.getMyProfile(),
    ).thenAnswer((_) async => const CustomerProfile(id: 1, firstName: 'Ada'));
  });

  ProviderContainer container() {
    final c = ProviderContainer(
      overrides: [
        profileServiceProvider.overrideWithValue(profiles),
        authProvider.overrideWith((ref) => AuthNotifier(auth, storage)),
      ],
    );
    addTearDown(c.dispose);
    // The home tab keeps listening while the user changes.
    c.listen(myProfileProvider, (_, _) {});
    return c;
  }

  test('a guest sends no profile request', () async {
    final c = container();
    expect(await c.read(myProfileProvider.future), isNull);
    verifyNever(() => profiles.getMyProfile());
  });

  test('logging out drops the previous user\'s name', () async {
    storage.meta = {'userId': 1, 'email': 'a@b.c', 'role': 'INDIVIDUAL'};
    final c = container();
    await pumpEventQueue();
    expect((await c.read(myProfileProvider.future))?.firstName, 'Ada');
    await c.read(authProvider.notifier).logout();
    expect(await c.read(myProfileProvider.future), isNull);
  });
}
