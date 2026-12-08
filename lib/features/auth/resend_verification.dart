import 'dart:async';

import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api/app_exception.dart';
import '../../core/services/auth_service.dart';
import '../../core/theme/vendora_tokens.dart';
import '../shared/widgets/app_button.dart';

/// "Resend verification email" action with a 60 s cooldown and its own
/// confirmation / error line. The backend always answers 200 (no enumeration)
/// and rate-limits with 429.
class ResendVerification extends ConsumerStatefulWidget {
  const ResendVerification({
    super.key,
    required this.email,
    this.label,
    this.variant = AppButtonVariant.secondary,
    this.icon,
    this.initialCooldown = 0,
    this.expanded = true,
  });

  final String email;

  /// Idle label; defaults to `authLinks.resend`.
  final String? label;
  final AppButtonVariant variant;
  final IconData? icon;

  /// Seconds the button starts disabled (the mail was just sent).
  final int initialCooldown;
  final bool expanded;

  static const int cooldownSeconds = 60;

  @override
  ConsumerState<ResendVerification> createState() => _ResendVerificationState();
}

class _ResendVerificationState extends ConsumerState<ResendVerification> {
  Timer? _timer;
  int _left = 0;
  bool _loading = false;
  bool _sent = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.initialCooldown > 0) _startCooldown(widget.initialCooldown);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startCooldown(int seconds) {
    _timer?.cancel();
    _left = seconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() => _left--);
      if (_left <= 0) timer.cancel();
    });
  }

  Future<void> _send() async {
    setState(() {
      _loading = true;
      _sent = false;
      _error = null;
    });
    try {
      await ref
          .read(authServiceProvider)
          .resendVerification(widget.email.trim());
      if (!mounted) return;
      setState(() => _sent = true);
      _startCooldown(ResendVerification.cooldownSeconds);
    } catch (e) {
      if (!mounted) return;
      final tooMany = e is DioException && e.response?.statusCode == 429;
      setState(
        () => _error = tooMany
            ? 'authLinks.tooManyRequests'.tr()
            : appExceptionText(e),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _clock(int s) => '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final cooling = _left > 0;
    final canSend = !cooling && widget.email.trim().isNotEmpty;
    return Column(
      crossAxisAlignment: widget.expanded
          ? CrossAxisAlignment.stretch
          : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        AppButton(
          label: cooling
              ? 'authLinks.resendIn'.tr(args: [_clock(_left)])
              : (widget.label ?? 'authLinks.resend'.tr()),
          variant: widget.variant,
          icon: cooling ? null : widget.icon,
          expanded: widget.expanded,
          loading: _loading,
          onPressed: canSend ? _send : null,
        ),
        if (_sent || _error != null)
          Padding(
            padding: const EdgeInsets.only(top: VendoraTokens.s8),
            child: Semantics(
              liveRegion: true,
              child: Text(
                _error ?? 'authLinks.resendSent'.tr(),
                textAlign: widget.expanded ? TextAlign.center : TextAlign.start,
                style: tt.bodySmall!.copyWith(
                  color: _error != null ? t.error : t.ok,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
