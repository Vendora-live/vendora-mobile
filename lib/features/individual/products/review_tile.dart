import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../../core/models/review.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../shared/widgets/star_rating.dart';
import '../../shared/widgets/verified_badge.dart';

/// One product review: masked reviewer name, then a "Verified buyer" badge
/// (only buyers who received the product can review).
class ReviewTile extends StatelessWidget {
  const ReviewTile({super.key, required this.review});

  final Review review;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final date = review.createdAt;
    final comment = review.commentText?.trim() ?? '';
    final locale = Localizations.maybeLocaleOf(context)?.toString() ?? 'en';
    return DecoratedBox(
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(t.radiusInput),
        border: Border.all(color: t.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(VendoraTokens.s12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    review.reviewerName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tt.labelLarge!.copyWith(
                      color: t.fg,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (date != null)
                  Text(
                    DateFormat.yMMMd(locale).format(date),
                    style: tt.bodySmall!.copyWith(color: t.muted),
                  ),
              ],
            ),
            const SizedBox(height: VendoraTokens.s4),
            Row(
              children: [
                const VerifiedBadge(),
                const SizedBox(width: VendoraTokens.s6),
                Text(
                  'reviews.verifiedBuyer'.tr(),
                  style: tt.bodySmall!.copyWith(
                    color: t.muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: VendoraTokens.s6),
            StarRating(value: review.starRating.toDouble()),
            if (comment.isNotEmpty) ...[
              const SizedBox(height: VendoraTokens.s6),
              Text(comment, style: tt.bodyMedium!.copyWith(color: t.fg)),
            ],
          ],
        ),
      ),
    );
  }
}
