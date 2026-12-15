import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/api/app_exception.dart';
import '../../core/models/auth_response.dart';
import '../../core/auth/google_auth_gateway.dart';
import '../../core/theme/vendora_tokens.dart';
import '../shared/providers/auth_provider.dart';
import '../shared/widgets/app_button.dart';
import '../shared/widgets/app_text_field.dart';
import 'auth_widgets.dart';
import 'google_sign_in_button.dart';
import 'resend_verification.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.initialPendingToken});

  /// Set when another screen (register + Google) already hit the 2FA step.
  final String? initialPendingToken;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _totpCtrl = TextEditingController();

  bool _isLoading = false;
  String? _error;
  String? _emailError;
  String? _passwordError;
  bool _requiresTwoFactor = false;
  String? _pendingToken;
  bool _unverified = false;

  @override
  void initState() {
    super.initState();
    final pending = widget.initialPendingToken;
    if (pending != null) {
      _requiresTwoFactor = true;
      _pendingToken = pending;
    }
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _totpCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final email = _emailCtrl.text.trim();
    setState(() {
      _error = null;
      _unverified = false;
      _emailError = email.isEmpty ? 'auth.emailRequired'.tr() : null;
      _passwordError = _passwordCtrl.text.isEmpty
          ? 'auth.passwordRequired'.tr()
          : null;
    });
    if (_emailError != null || _passwordError != null) return;

    setState(() => _isLoading = true);
    try {
      final auth = await ref
          .read(authProvider.notifier)
          .login(email, _passwordCtrl.text);
      if (!mounted) return;
      if (auth.requiresTwoFactor) {
        setState(() {
          _requiresTwoFactor = true;
          _pendingToken = auth.twoFactorPendingToken;
        });
      } else {
        context.go('/individual/home');
      }
    } catch (e) {
      if (mounted) {
        final ex = AppException.from(e);
        if (ex is ValidationException &&
            ex.errorKey == 'ACCOUNT_IS_NOT_VERIFIED') {
          setState(() => _unverified = true);
        } else {
          setState(
            () => _error = authErrorMessage(e, unauthorizedIsBadLogin: true),
          );
        }
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _onGoogleResult(AuthResponse auth) {
    if (auth.requiresTwoFactor) {
      setState(() {
        _error = null;
        _requiresTwoFactor = true;
        _pendingToken = auth.twoFactorPendingToken;
      });
    } else {
      context.go('/individual/home');
    }
  }

  Future<void> _verifyTotp() async {
    // A TOTP (6 digits) or a recovery code (`abcd-efgh`): the server decides.
    if (_totpCtrl.text.trim().isEmpty) {
      setState(() => _error = 'auth.totp.invalidCode'.tr());
      return;
    }
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      await ref
          .read(authProvider.notifier)
          .verifyTotp(_pendingToken!, _totpCtrl.text.trim());
      if (mounted) context.go('/individual/home');
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = authErrorMessage(e, unauthorizedIsBadLogin: true),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: _requiresTwoFactor
          ? 'auth.totp.title'.tr()
          : 'auth.welcomeBack'.tr(),
      subtitle: _requiresTwoFactor
          ? 'auth.totp.subtitle'.tr()
          : 'auth.subtitle'.tr(),
      children: [
        if (_error != null) AuthErrorBanner(_error!),
        if (_unverified && !_requiresTwoFactor) _unverifiedNotice(),
        if (_requiresTwoFactor) ..._totpStep() else ..._credentialsStep(),
      ],
    );
  }

  List<Widget> _credentialsStep() {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return [
      AppTextField(
        label: 'auth.email'.tr(),
        controller: _emailCtrl,
        errorText: _emailError,
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.next,
        autofillHints: const [AutofillHints.email],
        onChanged: (_) {
          if (_emailError != null) setState(() => _emailError = null);
        },
      ),
      const SizedBox(height: VendoraTokens.s16),
      AppTextField(
        label: 'auth.password'.tr(),
        controller: _passwordCtrl,
        errorText: _passwordError,
        obscure: true,
        toggleTooltip: 'auth.showPassword'.tr(),
        textInputAction: TextInputAction.done,
        autofillHints: const [AutofillHints.password],
        onChanged: (_) {
          if (_passwordError != null) setState(() => _passwordError = null);
        },
        onSubmitted: (_) => _login(),
      ),
      Align(
        alignment: Alignment.centerRight,
        child: AppButton(
          label: 'auth.forgotPassword'.tr(),
          variant: AppButtonVariant.text,
          onPressed: () => context.push('/forgot-password'),
        ),
      ),
      const SizedBox(height: VendoraTokens.s8),
      AppButton(
        label: 'auth.loginButton'.tr(),
        expanded: true,
        loading: _isLoading,
        onPressed: _login,
      ),
      const SizedBox(height: VendoraTokens.s20),
      Row(
        children: [
          Expanded(child: Divider(color: t.line)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: VendoraTokens.s16),
            child: Text(
              'auth.or'.tr(),
              style: tt.bodySmall!.copyWith(color: t.muted),
            ),
          ),
          Expanded(child: Divider(color: t.line)),
        ],
      ),
      const SizedBox(height: VendoraTokens.s16),
      if (ref.watch(googleSignInEnabledProvider)) ...[
        GoogleSignInButton(
          onResult: _onGoogleResult,
          onError: (e) => setState(() => _error = appExceptionText(e)),
        ),
        const SizedBox(height: VendoraTokens.s12),
      ],
      AppButton(
        label: 'auth.registerButton'.tr(),
        variant: AppButtonVariant.secondary,
        expanded: true,
        onPressed: () => context.push('/register'),
      ),
    ];
  }

  Widget _unverifiedNotice() {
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.mark_email_unread_outlined, color: t.error, size: 20),
          const SizedBox(width: VendoraTokens.s10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'authLinks.unverifiedTitle'.tr(),
                  style: tt.labelLarge!.copyWith(color: t.fg),
                ),
                const SizedBox(height: VendoraTokens.s4),
                Text(
                  'authLinks.unverifiedBody'.tr(),
                  style: tt.bodySmall!.copyWith(color: t.muted),
                ),
                ResendVerification(
                  email: _emailCtrl.text,
                  label: 'authLinks.resendVerification'.tr(),
                  variant: AppButtonVariant.text,
                  icon: Icons.send_rounded,
                  expanded: false,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _totpStep() {
    return [
      AppTextField(
        label: 'auth.totp.code'.tr(),
        controller: _totpCtrl,
        hint: 'auth.totp.recoveryHint'.tr(),
        keyboardType: TextInputType.text,
        textInputAction: TextInputAction.done,
        autofillHints: const [AutofillHints.oneTimeCode],
        onSubmitted: (_) => _verifyTotp(),
      ),
      const SizedBox(height: VendoraTokens.s24),
      AppButton(
        label: 'auth.totp.verify'.tr(),
        expanded: true,
        loading: _isLoading,
        onPressed: _verifyTotp,
      ),
      const SizedBox(height: VendoraTokens.s12),
      AppButton(
        label: 'auth.totp.back'.tr(),
        variant: AppButtonVariant.text,
        icon: Icons.arrow_back_rounded,
        onPressed: () => setState(() {
          _requiresTwoFactor = false;
          _pendingToken = null;
          _totpCtrl.clear();
          _error = null;
        }),
      ),
    ];
  }
}
