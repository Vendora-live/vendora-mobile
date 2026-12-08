import 'package:flutter/material.dart';
import '../../../core/theme/vendora_tokens.dart';

/// Colour scheme of a banner: all stay on the brand teal / soft mint palette.
/// primary = onPrimary on primary; soft = softFg on soft; deep = soft on
/// softFg (inverse of soft).
enum PromoTone { primary, soft, deep }

class PromoBanner extends StatelessWidget {
  const PromoBanner({
    super.key,
    required this.title,
    this.subtitle,
    required this.icon,
    this.onTap,
    this.tone = PromoTone.primary,
  });

  /// (background, foreground) of [tone].
  static (Color, Color) colorsFor(VendoraTokens t, PromoTone tone) =>
      switch (tone) {
        PromoTone.primary => (t.primary, t.onPrimary),
        PromoTone.soft => (t.soft, t.softFg),
        PromoTone.deep => (t.softFg, t.soft),
      };

  final PromoTone tone;

  final String title;
  final String? subtitle;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final (bg, fg) = colorsFor(t, tone);
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(t.radiusSheet),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          key: const Key('promoBanner'),
          height: t.promoHeight,
          child: Stack(
            children: [
              // Decorative translucent circle (top-right), per the mockup.
              Positioned(
                right: -30,
                top: -30,
                child: ExcludeSemantics(
                  child: Container(
                    width: 140,
                    height: 140,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: fg.withValues(alpha: 0.12),
                    ),
                  ),
                ),
              ),
              Positioned.fill(child: _row(fg, tt)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(Color fg, TextTheme tt) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: VendoraTokens.s16),
    child: Row(
      children: [
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (subtitle != null)
                Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.labelSmall!.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: tt.titleMedium!.copyWith(color: fg),
              ),
            ],
          ),
        ),
        ExcludeSemantics(child: Icon(icon, size: 40, color: fg)),
      ],
    ),
  );
}
