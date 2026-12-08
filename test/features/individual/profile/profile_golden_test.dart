import 'package:vendora_mobile/features/individual/profile/profile_screen.dart';
import '../../../support/golden_screen.dart';
import '../../../support/signed_in.dart';

void main() {
  screenGolden(
    'profile_screen',
    () => const ProfileScreen(),
    overrides: signedInOverrides(),
    height: 760,
  );
}
