import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/vendora_tokens.dart';
import '../shared/widgets/app_button.dart';
import 'auth_widgets.dart';
import 'resend_verification.dart';

/// Shown after registration: the verification mail is on its way.
class CheckInboxScreen extends StatelessWidget {
  const CheckInboxScreen({super.key, required this.email});

  final String email;

  @override
  Widget build(BuildContext context) {
    return AuthStatusScaffold(
      icon: Icons.mark_email_unread_outlined,
      title: 'authLinks.inboxTitle'.tr(),
      highlight: email,
      body: 'authLinks.inboxBody'.tr(),
      children: [
        AppButton(
          label: 'auth.backToLogin'.tr(),
          expanded: true,
          onPressed: () => context.go('/login'),
        ),
        const SizedBox(height: VendoraTokens.s12),
        ResendVerification(
          email: email,
          initialCooldown: ResendVerification.cooldownSeconds,
        ),
      ],
    );
  }
}
