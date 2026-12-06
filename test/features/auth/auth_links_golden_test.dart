import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vendora_mobile/core/services/auth_service.dart';
import 'package:vendora_mobile/features/auth/check_inbox_screen.dart';
import 'package:vendora_mobile/features/auth/reset_password_screen.dart';
import 'package:vendora_mobile/features/auth/verify_email_screen.dart';

import '../../support/golden_screen.dart';
import '../../support/signed_in.dart';

void main() {
  screenGolden(
    'check_inbox_screen',
    () => const CheckInboxScreen(email: 'ayse.k@gmail.com'),
    overrides: [authServiceProvider.overrideWithValue(MockAuthService())],
  );
  screenGolden(
    'reset_password_screen',
    () => const ResetPasswordScreen(token: 'tok'),
    overrides: [authServiceProvider.overrideWithValue(MockAuthService())],
  );
  screenGolden(
    'verify_email_screen',
    () => const VerifyEmailScreen(token: 'tok'),
    overrides: <Override>[
      verifyEmailProvider('tok').overrideWith((ref) async {}),
    ],
  );
}
