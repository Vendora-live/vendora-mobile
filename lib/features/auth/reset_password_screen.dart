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

/// Backend `MessageType` names for a dead reset link.
const _deadTokenKeys = {
  'INVALID_VERIFICATION_TOKEN',
  'TOKEN_HAS_EXPIRED',
  'TOKEN_HAS_ALREADY_BEEN_USED',
};

enum _ResetStep { form, success, invalidToken }

/// Opened from the mail link (`/reset-password?token=`).
class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key, required this.token});

  final String? token;

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _pwCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  _ResetStep _step = _ResetStep.form;
  bool _loading = false;
  String? _error;
  String? _pwError;
  String? _confirmError;

  @override
  void dispose() {
    _pwCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final pw = _pwCtrl.text;
    setState(() {
      _error = null;
      _pwError = pw.isEmpty
          ? 'auth.required'.tr()
          : (pw.length < 6 ? 'auth.passwordTooShort'.tr() : null);
      _confirmError = _confirmCtrl.text != pw
          ? 'auth.passwordMismatch'.tr()
          : null;
    });
    if (_pwError != null || _confirmError != null) return;

    setState(() => _loading = true);
    try {
      await ref.read(authServiceProvider).resetPassword(widget.token!, pw);
      if (mounted) setState(() => _step = _ResetStep.success);
    } catch (e) {
      if (!mounted) return;
      final ex = AppException.from(e);
      if (ex is ValidationException && _deadTokenKeys.contains(ex.errorKey)) {
        setState(() => _step = _ResetStep.invalidToken);
      } else {
        setState(() => _error = appExceptionText(e));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _requestNewLink() => AppButton(
    label: 'authLinks.requestNewLink'.tr(),
    expanded: true,
    onPressed: () => context.go('/forgot-password'),
  );

  Widget _backToLogin({bool text = false}) => AppButton(
    label: 'auth.backToLogin'.tr(),
    variant: text ? AppButtonVariant.text : AppButtonVariant.secondary,
    expanded: !text,
    icon: text ? Icons.arrow_back_rounded : null,
    onPressed: () => context.go('/login'),
  );

  @override
  Widget build(BuildContext context) {
    final token = widget.token;
    if (token == null || token.isEmpty) {
      return AuthStatusScaffold(
        icon: Icons.link_off_rounded,
        isError: true,
        title: 'authLinks.resetMissingTitle'.tr(),
        body: 'authLinks.resetMissingBody'.tr(),
        children: [
          _requestNewLink(),
          const SizedBox(height: VendoraTokens.s8),
          _backToLogin(text: true),
        ],
      );
    }
    return switch (_step) {
      _ResetStep.success => AuthStatusScaffold(
        icon: Icons.check_circle_outline_rounded,
        title: 'authLinks.resetSuccessTitle'.tr(),
        body: 'authLinks.resetSuccessBody'.tr(),
        children: [
          AppButton(
            label: 'auth.loginButton'.tr(),
            expanded: true,
            onPressed: () => context.go('/login'),
          ),
        ],
      ),
      _ResetStep.invalidToken => AuthStatusScaffold(
        icon: Icons.schedule_rounded,
        isError: true,
        title: 'authLinks.resetInvalidTitle'.tr(),
        body: 'authLinks.resetInvalidBody'.tr(),
        children: [
          _requestNewLink(),
          const SizedBox(height: VendoraTokens.s8),
          _backToLogin(text: true),
        ],
      ),
      _ResetStep.form => AuthScaffold(
        title: 'authLinks.resetTitle'.tr(),
        subtitle: 'authLinks.resetSubtitle'.tr(),
        children: [
          if (_error != null) AuthErrorBanner(_error!),
          AppTextField(
            label: 'authLinks.newPassword'.tr(),
            controller: _pwCtrl,
            errorText: _pwError,
            obscure: true,
            toggleTooltip: 'auth.showPassword'.tr(),
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.newPassword],
            onChanged: (_) {
              if (_pwError != null) setState(() => _pwError = null);
            },
          ),
          const SizedBox(height: VendoraTokens.s16),
          AppTextField(
            label: 'authLinks.confirmNewPassword'.tr(),
            controller: _confirmCtrl,
            errorText: _confirmError,
            obscure: true,
            toggleTooltip: 'auth.showPassword'.tr(),
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.newPassword],
            onChanged: (_) {
              if (_confirmError != null) setState(() => _confirmError = null);
            },
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: VendoraTokens.s24),
          AppButton(
            label: 'authLinks.resetSubmit'.tr(),
            expanded: true,
            loading: _loading,
            onPressed: _submit,
          ),
        ],
      ),
    };
  }
}
