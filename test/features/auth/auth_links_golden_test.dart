import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vendora_mobile/core/services/auth_service.dart';
import 'package:vendora_mobile/features/auth/check_inbox_screen.dart';
import 'package:vendora_mobile/features/auth/reset_password_screen.dart';
import 'package:vendora_mobile/features/auth/verify_email_screen.dart';

import '../../support/golden_screen.dart';
import '../../support/signed_in.dart';

// Local copy of the Phase 3 E strings so goldens render before the i18n merge.
const _i18n = ['test/features/auth/auth_links_i18n.json'];

void main() {
  screenGolden(
    'check_inbox_screen',
    () => const CheckInboxScreen(email: 'ayse.k@gmail.com'),
    overrides: [authServiceProvider.overrideWithValue(MockAuthService())],
    extraI18n: _i18n,
  );
  screenGolden(
    'reset_password_screen',
    () => const ResetPasswordScreen(token: 'tok'),
    overrides: [authServiceProvider.overrideWithValue(MockAuthService())],
    extraI18n: _i18n,
  );
  screenGolden(
    'verify_email_screen',
    () => const VerifyEmailScreen(token: 'tok'),
    overrides: <Override>[
      verifyEmailProvider('tok').overrideWith((ref) async {}),
    ],
    extraI18n: _i18n,
  );
}
