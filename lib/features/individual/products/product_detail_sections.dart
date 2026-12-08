import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/models/product.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/providers/my_reviews_provider.dart';
import '../../shared/providers/product_reviews_provider.dart';
import '../../shared/sheets/product_review_sheet.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/login_prompt.dart';
import '../../shared/widgets/reviewed_label.dart';
import '../../shared/widgets/skeleton.dart';
import '../../shared/widgets/star_rating.dart';
import 'ask_question_sheet.dart';
import 'product_questions_controller.dart';
import 'products_controller.dart';
import 'question_tile.dart';
import 'review_tile.dart';

const int _previewCount = 3;

/// Stars + average + review count under the price; opens all reviews.
class RatingSummary extends StatelessWidget {
  const RatingSummary({super.key, required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final count = product.reviewCount ?? 0;
    final avg = product.averageRating;
    final locale = Localizations.maybeLocaleOf(context)?.toString() ?? 'en';
    final hasReviews = count > 0 && avg != null;
    return InkWell(
      key: const Key('detail.rating'),
      onTap: () => context.push('/individual/products/${product.id}/reviews'),
      borderRadius: BorderRadius.circular(t.radiusInput),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: t.minTouch),
        child: Row(
          children: [
            if (hasReviews) ...[
              StarRating(value: avg, size: 18),
              const SizedBox(width: VendoraTokens.s6),
              Text(
                NumberFormat.decimalPatternDigits(
                  locale: locale,
                  decimalDigits: 1,
                ).format(avg),
                style: tt.labelLarge!.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(width: VendoraTokens.s6),
              Text(
                '· ${'reviews.count'.tr(args: ['$count'])}',
                style: tt.bodySmall!.copyWith(color: t.muted),
              ),
            ] else
              Text(
                'reviews.noneYet'.tr(),
                style: tt.bodyMedium!.copyWith(color: t.muted),
              ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.actionKey,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final Key actionKey;
  final String? actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(title, style: Theme.of(context).textTheme.titleMedium),
      ),
      if (actionLabel != null)
        TextButton(
          key: actionKey,
          style: TextButton.styleFrom(
            minimumSize: Size(context.tokens.minTouch, context.tokens.minTouch),
          ),
          onPressed: onAction,
          child: Text(actionLabel!),
        ),
    ],
  );
}

/// Inline failure of a section: the rest of the page keeps working.
class _SectionError extends StatelessWidget {
  const _SectionError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          'errors.unknown'.tr(),
          style: Theme.of(
            context,
          ).textTheme.bodyMedium!.copyWith(color: context.tokens.muted),
        ),
      ),
      TextButton(
        style: TextButton.styleFrom(
          minimumSize: Size(context.tokens.minTouch, context.tokens.minTouch),
        ),
        onPressed: onRetry,
        child: Text('common.retry'.tr()),
      ),
    ],
  );
}

Widget _loading() => const Padding(
  padding: EdgeInsets.symmetric(vertical: VendoraTokens.s6),
  child: Skeleton(shape: SkeletonShape.listTile),
);

Widget _stacked(List<Widget> tiles) => Column(
  children: [
    for (final w in tiles)
      Padding(
        padding: const EdgeInsets.only(bottom: VendoraTokens.s8),
        child: w,
      ),
  ],
);

/// First reviews of a product + "see all" + "write a review".
class ProductReviewsSection extends ConsumerWidget {
  const ProductReviewsSection({super.key, required this.product});

  final Product product;

  Future<void> _write(BuildContext context, WidgetRef ref) async {
    if (ref.read(authProvider) == null) {
      showLoginRequired(context);
      return;
    }
    final done = await showProductReviewSheet(
      context,
      productId: product.id,
      productName: product.name,
    );
    if (done == true) {
      ref.invalidate(productDetailProvider(product.id));
      ref.invalidate(reviewedProductIdsProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('reviews.submitted'.tr())));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(productReviewsProvider(product.id));
    final items = async.valueOrNull?.items ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(
          title: 'reviews.title'.tr(),
          actionKey: const Key('detail.seeAllReviews'),
          actionLabel: items.isEmpty ? null : 'reviews.seeAll'.tr(),
          onAction: () =>
              context.push('/individual/products/${product.id}/reviews'),
        ),
        async.when(
          loading: _loading,
          error: (_, _) => _SectionError(
            onRetry: () => ref.invalidate(productReviewsProvider(product.id)),
          ),
          data: (s) => s.items.isEmpty
              ? Padding(
                  padding: const EdgeInsets.only(bottom: VendoraTokens.s8),
                  child: Text(
                    'reviews.empty'.tr(),
                    style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                      color: context.tokens.muted,
                    ),
                  ),
                )
              : _stacked([
                  for (final r in s.items.take(_previewCount))
                    ReviewTile(review: r),
                ]),
        ),
        if (ref
                .watch(reviewedProductIdsProvider)
                .valueOrNull
                ?.contains(product.id) ??
            false)
          ReviewedLabel(
            key: const Key('detail.reviewed'),
            label: 'reviews.alreadyReviewed'.tr(),
          )
        else
          AppButton(
            key: const Key('detail.writeReview'),
            label: 'reviews.write'.tr(),
            icon: Icons.edit_outlined,
            variant: AppButtonVariant.secondary,
            expanded: true,
            onPressed: () => _write(context, ref),
          ),
      ],
    );
  }
}

/// First questions of a product + "see all" + "ask a question".
class ProductQuestionsSection extends ConsumerWidget {
  const ProductQuestionsSection({super.key, required this.product});

  final Product product;

  Future<void> _ask(BuildContext context, WidgetRef ref) async {
    if (ref.read(authProvider) == null) {
      showLoginRequired(context);
      return;
    }
    final done = await showAskQuestionSheet(
      context,
      productId: product.id,
      productName: product.name,
    );
    if (done == true && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('questions.submitted'.tr())));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(productQuestionsProvider(product.id));
    final items = async.valueOrNull?.items ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(
          title: 'questions.title'.tr(),
          actionKey: const Key('detail.seeAllQuestions'),
          actionLabel: items.isEmpty ? null : 'questions.seeAll'.tr(),
          onAction: () =>
              context.push('/individual/products/${product.id}/questions'),
        ),
        async.when(
          loading: _loading,
          error: (_, _) => _SectionError(
            onRetry: () => ref.invalidate(productQuestionsProvider(product.id)),
          ),
          data: (s) => s.items.isEmpty
              ? Padding(
                  padding: const EdgeInsets.only(bottom: VendoraTokens.s8),
                  child: Text(
                    'questions.empty'.tr(),
                    style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                      color: context.tokens.muted,
                    ),
                  ),
                )
              : _stacked([
                  for (final q in s.items.take(_previewCount))
                    QuestionTile(question: q),
                ]),
        ),
        AppButton(
          key: const Key('detail.askQuestion'),
          label: 'questions.ask'.tr(),
          icon: Icons.chat_bubble_outline_rounded,
          variant: AppButtonVariant.secondary,
          expanded: true,
          onPressed: () => _ask(context, ref),
        ),
      ],
    );
  }
}
