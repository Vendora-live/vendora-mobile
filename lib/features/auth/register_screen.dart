import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/vendora_tokens.dart';
import '../shared/providers/auth_provider.dart';
import '../shared/widgets/app_button.dart';
import '../shared/widgets/app_text_field.dart';
import 'auth_widgets.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _stateCtrl = TextEditingController();
  final _countryCtrl = TextEditingController();

  bool _isLoading = false;
  String? _error;
  String? _emailError;
  String? _passwordError;
  String? _confirmError;
  String? _ageError;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmPasswordCtrl.dispose();
    _ageCtrl.dispose();
    _cityCtrl.dispose();
    _stateCtrl.dispose();
    _countryCtrl.dispose();
    super.dispose();
  }

  bool _validate() {
    final email = _emailCtrl.text.trim();
    final pw = _passwordCtrl.text;
    final age = _ageCtrl.text.trim();
    String? ageError;
    if (age.isNotEmpty) {
      final n = int.tryParse(age);
      if (n == null || n < 1 || n > 150) ageError = 'auth.ageInvalid'.tr();
    }
    setState(() {
      _emailError = email.isEmpty
          ? 'auth.required'.tr()
          : (!email.contains('@') ? 'auth.emailInvalid'.tr() : null);
      _passwordError = pw.isEmpty
          ? 'auth.required'.tr()
          : (pw.length < 6 ? 'auth.passwordTooShort'.tr() : null);
      _confirmError = _confirmPasswordCtrl.text != pw
          ? 'auth.passwordMismatch'.tr()
          : null;
      _ageError = ageError;
    });
    return _emailError == null &&
        _passwordError == null &&
        _confirmError == null &&
        _ageError == null;
  }

  String? _opt(TextEditingController c) {
    final v = c.text.trim();
    return v.isEmpty ? null : v;
  }

  Future<void> _register() async {
    setState(() => _error = null);
    if (!_validate()) return;
    setState(() => _isLoading = true);
    try {
      await ref
          .read(authProvider.notifier)
          .register(
            email: _emailCtrl.text.trim(),
            password: _passwordCtrl.text,
            age: int.tryParse(_ageCtrl.text),
            city: _opt(_cityCtrl),
            state: _opt(_stateCtrl),
            country: _opt(_countryCtrl),
          );
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('auth.registerSuccess'.tr())));
        context.go('/login');
      }
    } catch (e) {
      if (mounted) setState(() => _error = authErrorMessage(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: VendoraTokens.s16);
    return AuthScaffold(
      title: 'auth.createAccount'.tr(),
      subtitle: 'auth.registerSubtitle'.tr(),
      children: [
        if (_error != null) AuthErrorBanner(_error!),
        AppTextField(
          label: 'auth.email'.tr(),
          controller: _emailCtrl,
          errorText: _emailError,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.email],
          onChanged: (_) => setState(() => _emailError = null),
        ),
        gap,
        AppTextField(
          label: 'auth.password'.tr(),
          controller: _passwordCtrl,
          errorText: _passwordError,
          obscure: true,
          toggleTooltip: 'auth.showPassword'.tr(),
          textInputAction: TextInputAction.next,
          onChanged: (_) => setState(() => _passwordError = null),
        ),
        gap,
        AppTextField(
          label: 'auth.confirmPassword'.tr(),
          controller: _confirmPasswordCtrl,
          errorText: _confirmError,
          obscure: true,
          toggleTooltip: 'auth.showPassword'.tr(),
          textInputAction: TextInputAction.next,
          onChanged: (_) => setState(() => _confirmError = null),
        ),
        gap,
        AppTextField(
          label: 'auth.age'.tr(),
          controller: _ageCtrl,
          errorText: _ageError,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
          onChanged: (_) => setState(() => _ageError = null),
        ),
        gap,
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: AppTextField(
                label: 'auth.city'.tr(),
                controller: _cityCtrl,
                textInputAction: TextInputAction.next,
              ),
            ),
            const SizedBox(width: VendoraTokens.s12),
            Expanded(
              child: AppTextField(
                label: 'auth.state'.tr(),
                controller: _stateCtrl,
                textInputAction: TextInputAction.next,
              ),
            ),
          ],
        ),
        gap,
        AppTextField(
          label: 'auth.country'.tr(),
          controller: _countryCtrl,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _register(),
        ),
        const SizedBox(height: VendoraTokens.s24),
        AppButton(
          label: 'auth.registerButton'.tr(),
          expanded: true,
          loading: _isLoading,
          onPressed: _register,
        ),
        const SizedBox(height: VendoraTokens.s12),
        Center(
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'auth.hasAccount'.tr(),
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium!.copyWith(color: context.tokens.muted),
              ),
              AppButton(
                label: 'auth.loginButton'.tr(),
                variant: AppButtonVariant.text,
                onPressed: () => context.pop(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
