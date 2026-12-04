import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../../core/api/app_exception.dart';
import '../../../core/theme/vendora_tokens.dart';

/// Centered error state: icon + translated message + retry button.
/// Never renders the raw error; unknown errors map to `errors.unknown`.
class ErrorRetryView extends StatelessWidget {
  const ErrorRetryView({super.key, required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Falls back so the view also works under a bare MaterialApp.
    final t =
        theme.extension<VendoraTokens>() ??
        (theme.brightness == Brightness.dark
            ? VendoraTokens.dark
            : VendoraTokens.light);
    final tt = Theme.of(context).textTheme;
    final e = AppException.from(error);
    final message = e is ValidationException && e.message != null
        ? e.message!
        : e.messageKey.tr();
    final icon = switch (e) {
      NetworkException() => Icons.wifi_off_rounded,
      RequestTimeoutException() => Icons.timer_off_outlined,
      _ => Icons.error_outline_rounded,
    };

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(VendoraTokens.s24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(child: Icon(icon, size: 48, color: t.error)),
            const SizedBox(height: VendoraTokens.s16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: tt.bodyMedium!.copyWith(color: t.fg),
            ),
            const SizedBox(height: VendoraTokens.s16),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: Size(t.minTouch, t.minTouch),
              ),
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: Text('common.retry'.tr()),
            ),
          ],
        ),
      ),
    );
  }
}
