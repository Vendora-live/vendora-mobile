import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/vendora_tokens.dart';

/// Read-only rating: 5 stars (full / half / empty) in the `rating` token.
/// `StarRating.compact` shows one star + [label] (e.g. "4,5").
class StarRating extends StatelessWidget {
  const StarRating({super.key, required this.value, this.size = 14})
    : label = null,
      _compact = false;

  const StarRating.compact({
    super.key,
    required this.value,
    required this.label,
    this.size = 14,
  }) : _compact = true;

  /// Average rating, 0–5.
  final double value;
  final double size;

  /// Formatted value shown next to the star in compact mode.
  final String? label;
  final bool _compact;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    if (_compact) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.star_rounded, size: size + 2, color: t.rating),
          const SizedBox(width: VendoraTokens.s4),
          Text(
            label!,
            style: Theme.of(
              context,
            ).textTheme.labelMedium!.copyWith(fontWeight: FontWeight.w800),
          ),
        ],
      );
    }
    // Half star from .5 up (3.2 → 3, 3.7 → 3½).
    final full = value.floor();
    final half = value - full >= 0.5;
    return Semantics(
      label: value.toStringAsFixed(1),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 5; i++)
            Icon(
              i < full
                  ? Icons.star_rounded
                  : (i == full && half)
                  ? Icons.star_half_rounded
                  : Icons.star_outline_rounded,
              size: size,
              color: i < full || (i == full && half)
                  ? t.rating
                  : t.muted.withValues(alpha: 0.45),
            ),
        ],
      ),
    );
  }
}

/// Tap-to-rate input: tapping the n-th star selects n, which fills stars
/// 1…n from the left. Each star is a >= 48dp target.
class StarRatingInput extends StatelessWidget {
  const StarRatingInput({
    super.key,
    required this.value,
    required this.onChanged,
    this.enabled = true,
    this.starSize = 28,
  });

  /// Selected stars, 0 (none) – 5.
  final int value;
  final ValueChanged<int> onChanged;
  final bool enabled;
  final double starSize;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var n = 1; n <= 5; n++)
          Semantics(
            key: Key('starInput.$n'),
            label: 'reviews.starLabel'.tr(namedArgs: {'n': '$n'}),
            button: true,
            selected: n <= value,
            excludeSemantics: true,
            child: InkResponse(
              onTap: enabled ? () => onChanged(n) : null,
              radius: t.minTouch / 2,
              child: SizedBox.square(
                dimension: t.minTouch,
                child: Center(
                  child: AnimatedSwitcher(
                    duration: VendoraTokens.durFast,
                    child: Icon(
                      n <= value
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      key: ValueKey(n <= value),
                      size: starSize,
                      color: n <= value ? t.rating : t.muted,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
