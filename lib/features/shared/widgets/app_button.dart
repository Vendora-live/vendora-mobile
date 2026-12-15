import 'package:flutter/material.dart';
import '../../../core/theme/vendora_tokens.dart';
import 'pressable.dart';

enum AppButtonVariant { primary, secondary, text, destructive }

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.loading = false,
    this.expanded = false,
    this.icon,
    this.leading,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final bool loading;
  final bool expanded;
  final IconData? icon;

  /// Custom widget before the label (e.g. a brand logo) instead of [icon].
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final onTap = loading ? null : onPressed;
    final spinnerColor = switch (variant) {
      AppButtonVariant.primary => t.onPrimary,
      AppButtonVariant.destructive => t.card,
      _ => t.primary,
    };
    final child = loading
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: spinnerColor,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leading != null) ...[
                leading!,
                const SizedBox(width: VendoraTokens.s8),
              ] else if (icon != null) ...[
                Icon(icon, size: 18),
                const SizedBox(width: VendoraTokens.s6),
              ],
              Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
            ],
          );
    final Widget button = switch (variant) {
      AppButtonVariant.primary => FilledButton(onPressed: onTap, child: child),
      AppButtonVariant.secondary => OutlinedButton(
        onPressed: onTap,
        child: child,
      ),
      AppButtonVariant.text => TextButton(onPressed: onTap, child: child),
      AppButtonVariant.destructive => FilledButton(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          backgroundColor: t.error,
          foregroundColor: t.card,
        ),
        child: child,
      ),
    };
    return Pressable(
      enabled: onTap != null,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: expanded ? double.infinity : 64,
          minHeight: t.minTouch,
        ),
        child: button,
      ),
    );
  }
}
