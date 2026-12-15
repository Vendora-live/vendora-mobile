import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/api/app_exception.dart';
import '../../core/theme/vendora_tokens.dart';

/// Maps any thrown error to a translated, user-safe message.
/// Never shows the raw error. Field validation keeps the backend text, because
/// it names the field; other backend errors use their `errorKey` translation.
String authErrorMessage(
  Object error, {
  bool unauthorizedIsBadLogin = false,
  bool Function(String key)? exists,
  String Function(String key)? translate,
}) {
  final e = AppException.from(error);
  if (e is ValidationException &&
      e.errorKey == 'VALIDATION_ERROR' &&
      e.message != null) {
    return e.message!;
  }
  if (unauthorizedIsBadLogin && e is UnauthorizedException) {
    return 'auth.invalidCredentials'.tr();
  }
  return appExceptionText(e, exists: exists, translate: translate);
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

/// Centered result view (check inbox, verified, expired, ...): a round icon,
/// a title, an optional body and the actions below.
class AuthStatusScaffold extends StatelessWidget {
  const AuthStatusScaffold({
    super.key,
    required this.icon,
    required this.title,
    this.body,
    this.highlight,
    this.isError = false,
    this.loading = false,
    this.children = const [],
  });

  final IconData icon;
  final String title;
  final String? body;

  /// Bold line under the title (e.g. the email the mail was sent to).
  final String? highlight;
  final bool isError;
  final bool loading;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(VendoraTokens.s24),
          child: Column(
            children: [
              const SizedBox(height: VendoraTokens.s32),
              ExcludeSemantics(
                child: Container(
                  width: 88,
                  height: 88,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isError ? t.bg : t.soft,
                    border: isError ? Border.all(color: t.line) : null,
                  ),
                  child: loading
                      ? const CircularProgressIndicator()
                      : Icon(
                          icon,
                          size: 40,
                          color: isError ? t.muted : t.softFg,
                        ),
                ),
              ),
              const SizedBox(height: VendoraTokens.s20),
              Semantics(
                header: true,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: tt.headlineSmall!.copyWith(color: t.fg),
                ),
              ),
              if (highlight != null) ...[
                const SizedBox(height: VendoraTokens.s8),
                Text(
                  highlight!,
                  textAlign: TextAlign.center,
                  style: tt.titleMedium!.copyWith(color: t.fg),
                ),
              ],
              if (body != null) ...[
                const SizedBox(height: VendoraTokens.s8),
                Text(
                  body!,
                  textAlign: TextAlign.center,
                  style: tt.bodyMedium!.copyWith(color: t.muted),
                ),
              ],
              const SizedBox(height: VendoraTokens.s24),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}
