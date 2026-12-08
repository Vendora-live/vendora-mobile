import 'package:flutter/material.dart';
import '../../../core/theme/vendora_tokens.dart';

/// Replaces a "rate / review" button once the user has already done it:
/// a full-width pill as tall as a button, in the "delivered" green pair so
/// it reads as a finished step.
class ReviewedLabel extends StatelessWidget {
  const ReviewedLabel({super.key, required this.label});

  /// Already translated, e.g. "Rated".
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final pair = t.tiles[2];
    return Container(
      constraints: BoxConstraints(minHeight: t.minTouch),
      padding: const EdgeInsets.symmetric(horizontal: VendoraTokens.s12),
      decoration: BoxDecoration(
        color: pair.bg,
        borderRadius: BorderRadius.circular(t.radiusPill),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ExcludeSemantics(
            child: Icon(Icons.check_circle_rounded, size: 18, color: pair.fg),
          ),
          const SizedBox(width: VendoraTokens.s6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelLarge!.copyWith(
                color: pair.fg,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
