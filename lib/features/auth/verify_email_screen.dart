import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/api/app_exception.dart';
import '../../core/services/auth_service.dart';
import '../../core/theme/vendora_tokens.dart';
import '../shared/widgets/app_button.dart';
import '../shared/widgets/app_text_field.dart';
import 'auth_widgets.dart';
import 'resend_verification.dart';

/// Calls `GET /api/auth/verify-email?token=` once per token.
final verifyEmailProvider = FutureProvider.autoDispose.family<void, String>(
  (ref, token) => ref.read(authServiceProvider).verifyEmail(token),
);

/// Opened from the mail link (`/verify-email?token=`).
class VerifyEmailScreen extends ConsumerWidget {
  const VerifyEmailScreen({super.key, required this.token});

  final String? token;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final token = this.token;
    if (token == null || token.isEmpty) {
      return _ResendForm(
        title: 'authLinks.verifyMissingTitle'.tr(),
        body: 'authLinks.verifyMissingBody'.tr(),
      );
    }
    return ref
        .watch(verifyEmailProvider(token))
        .when(
          loading: () => AuthStatusScaffold(
            icon: Icons.mark_email_read_outlined,
            title: 'authLinks.verifying'.tr(),
            loading: true,
          ),
          data: (_) => AuthStatusScaffold(
            icon: Icons.check_circle_outline_rounded,
            title: 'authLinks.verifySuccessTitle'.tr(),
            body: 'authLinks.verifySuccessBody'.tr(),
            children: [
              AppButton(
                label: 'auth.loginButton'.tr(),
                expanded: true,
                onPressed: () => context.go('/login'),
              ),
            ],
          ),
          error: (e, _) => AppException.from(e) is ValidationException
              ? _ResendForm(
                  title: 'authLinks.verifyExpiredTitle'.tr(),
                  body: 'authLinks.verifyExpiredBody'.tr(),
                )
              : AuthStatusScaffold(
                  icon: Icons.cloud_off_rounded,
                  isError: true,
                  title: 'authLinks.verifyFailedTitle'.tr(),
                  body: appExceptionText(e),
                  children: [
                    AppButton(
                      label: 'common.retry'.tr(),
                      expanded: true,
                      onPressed: () => ref.invalidate(verifyEmailProvider),
                    ),
                  ],
                ),
        );
  }
}

/// Invalid / expired / missing token: ask for the email and send a new mail.
class _ResendForm extends StatefulWidget {
  const _ResendForm({required this.title, required this.body});

  final String title;
  final String body;

  @override
  State<_ResendForm> createState() => _ResendFormState();
}

class _ResendFormState extends State<_ResendForm> {
  final _emailCtrl = TextEditingController();

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthStatusScaffold(
      icon: Icons.schedule_rounded,
      isError: true,
      title: widget.title,
      body: widget.body,
      children: [
        AppTextField(
          label: 'auth.email'.tr(),
          controller: _emailCtrl,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.email],
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: VendoraTokens.s16),
        ResendVerification(
          email: _emailCtrl.text,
          label: 'authLinks.resendNewLink'.tr(),
          variant: AppButtonVariant.primary,
        ),
        const SizedBox(height: VendoraTokens.s8),
        AppButton(
          label: 'auth.backToLogin'.tr(),
          variant: AppButtonVariant.text,
          icon: Icons.arrow_back_rounded,
          onPressed: () => context.go('/login'),
        ),
      ],
    );
  }
}
