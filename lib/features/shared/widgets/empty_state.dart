import 'package:flutter/material.dart';
import '../../../core/theme/vendora_tokens.dart';
import 'app_button.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(VendoraTokens.s24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Illustration(icon: icon),
            const SizedBox(height: VendoraTokens.s16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: tt.titleMedium!.copyWith(color: t.fg),
            ),
            if (message != null) ...[
              const SizedBox(height: VendoraTokens.s6),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: tt.bodyMedium!.copyWith(color: t.muted),
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: VendoraTokens.s16),
              AppButton(label: actionLabel!, onPressed: onAction),
            ],
          ],
        ),
      ),
    );
  }
}

/// Soft composed illustration: layered circles with the icon on a raised
/// disc, plus a few small accent dots. Only tokens, no image assets.
class _Illustration extends StatelessWidget {
  const _Illustration({required this.icon});

  final IconData icon;

  static Widget _disc(double size, Color color, {List<BoxShadow>? shadow}) =>
      DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: shadow,
        ),
        child: SizedBox.square(dimension: size),
      );

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return ExcludeSemantics(
      child: SizedBox.square(
        key: const Key('emptyState.illustration'),
        dimension: 132,
        child: Stack(
          alignment: Alignment.center,
          children: [
            _disc(132, t.soft.withValues(alpha: 0.7)),
            _disc(100, t.soft),
            _disc(68, t.card, shadow: t.cardShadow),
            Icon(icon, size: 32, color: t.softFg),
            Positioned(top: 8, right: 14, child: _disc(16, t.tiles[1].bg)),
            Positioned(bottom: 14, left: 6, child: _disc(12, t.tiles[0].bg)),
            Positioned(bottom: 6, right: 26, child: _disc(8, t.tiles[2].bg)),
          ],
        ),
      ),
    );
  }
}
