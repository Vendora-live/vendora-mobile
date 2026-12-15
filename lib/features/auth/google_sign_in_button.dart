import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/auth/google_auth_gateway.dart';
import '../../core/models/auth_response.dart';
import '../shared/providers/auth_provider.dart';
import '../shared/widgets/app_button.dart';
import 'google_logo.dart';

/// "Continue with Google": SDK → ID token → backend. A cancelled picker is
/// silent (no request, no error). Hidden when no web client id is configured.
class GoogleSignInButton extends ConsumerStatefulWidget {
  const GoogleSignInButton({
    super.key,
    required this.onResult,
    required this.onError,
  });

  /// Signed in, or `requiresTwoFactor` with a pending token.
  final void Function(AuthResponse auth) onResult;
  final void Function(Object error) onError;

  @override
  ConsumerState<GoogleSignInButton> createState() => _GoogleSignInButtonState();
}

class _GoogleSignInButtonState extends ConsumerState<GoogleSignInButton> {
  bool _loading = false;

  Future<void> _signIn() async {
    setState(() => _loading = true);
    try {
      final idToken = await ref
          .read(googleAuthGatewayProvider)
          .signInAndGetIdToken();
      if (idToken == null) return;
      final auth = await ref
          .read(authProvider.notifier)
          .loginWithGoogle(idToken);
      if (mounted) widget.onResult(auth);
    } catch (e) {
      if (mounted) widget.onError(e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(googleSignInEnabledProvider)) return const SizedBox.shrink();
    return AppButton(
      key: const Key('auth.google'),
      label: 'auth.continueWithGoogle'.tr(),
      variant: AppButtonVariant.secondary,
      leading: const GoogleLogo(),
      expanded: true,
      loading: _loading,
      onPressed: _signIn,
    );
  }
}
