import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vendora_tokens.dart';

/// Re-themes [base] with the orange seller accent. Fonts, page transitions and
/// every non-accent token stay as in [base]. The accent is applied to the
/// colour scheme (Material widgets) and to [VendoraTokens] (shared widgets
/// such as the floating nav read `context.tokens`).
ThemeData sellerTheme(ThemeData base) {
  final dark = base.brightness == Brightness.dark;
  final accent = dark
      ? AppColors.sellerAccentDark
      : AppColors.sellerAccentLight;
  final tokens = base.extension<VendoraTokens>()!;
  final onAccent = dark ? AppColors.sellerOnAccentDark : tokens.onPrimary;
  // Tinted pill / chip background and its readable foreground.
  final soft = Color.alphaBlend(accent.withValues(alpha: 0.16), tokens.card);
  final softFg = dark ? accent : Color.lerp(accent, tokens.fg, 0.4)!;

  return base.copyWith(
    colorScheme: base.colorScheme.copyWith(
      primary: accent,
      onPrimary: onAccent,
      secondary: accent,
      onSecondary: onAccent,
      primaryContainer: soft,
      onPrimaryContainer: softFg,
      inversePrimary: accent,
    ),
    extensions: [
      tokens.copyWith(
        primary: accent,
        onPrimary: onAccent,
        soft: soft,
        softFg: softFg,
      ),
    ],
  );
}
