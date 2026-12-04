import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/api/api_client.dart';
import '../../core/api/endpoints.dart';
import '../../core/theme/vendora_tokens.dart';
import '../shared/widgets/app_button.dart';
import '../shared/widgets/app_text_field.dart';
import 'auth_widgets.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _emailCtrl = TextEditingController();

  bool _isLoading = false;
  bool _sent = false;
  String? _error;
  String? _emailError;

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _emailCtrl.text.trim();
    setState(() {
      _error = null;
      _emailError = email.isEmpty ? 'auth.emailRequired'.tr() : null;
    });
    if (_emailError != null) return;

    setState(() => _isLoading = true);
    try {
      await ref
          .read(dioProvider)
          .post(Endpoints.forgotPassword, data: {'email': email});
      if (mounted) setState(() => _sent = true);
    } catch (e) {
      if (mounted) setState(() => _error = authErrorMessage(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'auth.forgotPasswordScreen.title'.tr(),
      subtitle: 'auth.forgotPasswordScreen.subtitle'.tr(),
      children: _sent ? _success() : _form(),
    );
  }

  List<Widget> _form() => [
    if (_error != null) AuthErrorBanner(_error!),
    AppTextField(
      label: 'auth.email'.tr(),
      controller: _emailCtrl,
      errorText: _emailError,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.done,
      autofillHints: const [AutofillHints.email],
      onChanged: (_) {
        if (_emailError != null) setState(() => _emailError = null);
      },
      onSubmitted: (_) => _submit(),
    ),
    const SizedBox(height: VendoraTokens.s24),
    AppButton(
      label: 'auth.forgotPasswordScreen.send'.tr(),
      expanded: true,
      loading: _isLoading,
      onPressed: _submit,
    ),
    const SizedBox(height: VendoraTokens.s12),
    Center(
      child: AppButton(
        label: 'auth.backToLogin'.tr(),
        variant: AppButtonVariant.text,
        icon: Icons.arrow_back_rounded,
        onPressed: () =>
            context.canPop() ? context.pop() : context.go('/login'),
      ),
    ),
  ];

  List<Widget> _success() {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return [
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(VendoraTokens.s16),
        decoration: BoxDecoration(
          color: t.soft,
          borderRadius: BorderRadius.circular(t.radiusCard),
        ),
        child: Row(
          children: [
            Icon(Icons.mark_email_read_outlined, color: t.ok, size: 24),
            const SizedBox(width: VendoraTokens.s12),
            Expanded(
              child: Text(
                'auth.forgotPasswordScreen.sent'.tr(),
                style: tt.bodyMedium!.copyWith(color: t.fg),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: VendoraTokens.s24),
      AppButton(
        label: 'auth.backToLogin'.tr(),
        variant: AppButtonVariant.secondary,
        expanded: true,
        onPressed: () => context.go('/login'),
      ),
    ];
  }
}
