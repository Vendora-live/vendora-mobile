import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/api/app_exception.dart';
import '../../core/theme/vendora_tokens.dart';

/// Maps any thrown error to a translated, user-safe message.
/// Never shows the raw error. Backend validation text is shown as is.
String authErrorMessage(Object error, {bool unauthorizedIsBadLogin = false}) {
  final e = AppException.from(error);
  if (e is ValidationException && e.message != null) return e.message!;
  if (unauthorizedIsBadLogin && e is UnauthorizedException) {
    return 'auth.invalidCredentials'.tr();
  }
  return e.messageKey.tr();
}

/// Shared frame of the auth screens: back button, logo, title, subtitle.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return Scaffold(
      appBar: context.canPop()
          ? AppBar(
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded),
                tooltip: 'common.back'.tr(),
                onPressed: () => context.pop(),
              ),
            )
          : null,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(VendoraTokens.s24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(t.radiusCard),
                child: Image.asset(
                  'assets/logo.png',
                  width: 56,
                  height: 56,
                  fit: BoxFit.cover,
                  semanticLabel: 'Vendora',
                ),
              ),
              const SizedBox(height: VendoraTokens.s24),
              Text(title, style: tt.headlineSmall!.copyWith(color: t.fg)),
              const SizedBox(height: VendoraTokens.s6),
              Text(subtitle, style: tt.bodyMedium!.copyWith(color: t.muted)),
              const SizedBox(height: VendoraTokens.s24),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

/// Form-level error (server/network). Field errors go under their fields.
class AuthErrorBanner extends StatelessWidget {
  const AuthErrorBanner(this.message, {super.key});
  final String message;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: VendoraTokens.s16),
      padding: const EdgeInsets.all(VendoraTokens.s12),
      decoration: BoxDecoration(
        color: t.soft,
        borderRadius: BorderRadius.circular(t.radiusInput),
        border: Border.all(color: t.error),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, color: t.error, size: 18),
          const SizedBox(width: VendoraTokens.s10),
          Expanded(
            child: Text(message, style: tt.bodySmall!.copyWith(color: t.fg)),
          ),
        ],
      ),
    );
  }
}
