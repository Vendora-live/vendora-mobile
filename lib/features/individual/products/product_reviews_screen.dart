import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/providers/my_reviews_provider.dart';
import '../../shared/providers/product_reviews_provider.dart';
import '../../shared/sheets/product_review_sheet.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/error_retry_view.dart';
import '../../shared/widgets/login_prompt.dart';
import '../../shared/widgets/paged_footer.dart';
import '../../shared/widgets/reviewed_label.dart';
import '../../shared/widgets/skeleton.dart';
import 'products_controller.dart';
import 'review_tile.dart';

/// All reviews of a product (paged) with a "Write a review" button.
class ProductReviewsScreen extends ConsumerWidget {
  const ProductReviewsScreen({super.key, required this.productId});

  final int productId;

  Future<void> _write(BuildContext context, WidgetRef ref) async {
    if (ref.read(authProvider) == null) {
      showLoginRequired(context);
      return;
    }
    final name =
        ref.read(productDetailProvider(productId)).valueOrNull?.name ?? '';
    final done = await showProductReviewSheet(
      context,
      productId: productId,
      productName: name,
    );
    if (done == true) {
      ref.invalidate(productDetailProvider(productId));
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
    final async = ref.watch(productReviewsProvider(productId));
    final t = context.tokens;
    return Scaffold(
      appBar: AppBar(title: Text('reviews.allTitle'.tr())),
      body: Column(
        children: [
          Expanded(
            child: async.when(
              loading: () => ListView.separated(
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.all(VendoraTokens.screenPadding),
                itemCount: 5,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: VendoraTokens.gridGap),
                itemBuilder: (_, _) =>
                    const Skeleton(shape: SkeletonShape.listTile),
              ),
              error: (e, _) => ErrorRetryView(
                error: e,
                onRetry: () =>
                    ref.invalidate(productReviewsProvider(productId)),
              ),
              data: (s) => s.items.isEmpty
                  ? EmptyState(
                      icon: Icons.rate_review_outlined,
                      title: 'reviews.empty'.tr(),
                      message: 'reviews.emptyHint'.tr(),
                    )
                  : RefreshIndicator(
                      color: t.primary,
                      onRefresh: () async {
                        ref.invalidate(productReviewsProvider(productId));
                        await ref.read(
                          productReviewsProvider(productId).future,
                        );
                      },
                      child: ListView.separated(
                        padding: const EdgeInsets.all(
                          VendoraTokens.screenPadding,
                        ),
                        itemCount: s.items.length + (s.hasMore ? 1 : 0),
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: VendoraTokens.gridGap),
                        itemBuilder: (context, i) => i == s.items.length
                            ? PagedFooter(
                                key: ValueKey(s.nextPage),
                                hasError: s.loadMoreError != null,
                                onLoadMore: () => ref
                                    .read(
                                      productReviewsProvider(
                                        productId,
                                      ).notifier,
                                    )
                                    .loadMore(),
                              )
                            : ReviewTile(review: s.items[i]),
                      ),
                    ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(VendoraTokens.screenPadding),
              child:
                  ref
                          .watch(reviewedProductIdsProvider)
                          .valueOrNull
                          ?.contains(productId) ??
                      false
                  ? ReviewedLabel(
                      key: const Key('reviews.reviewed'),
                      label: 'reviews.alreadyReviewed'.tr(),
                    )
                  : AppButton(
                      key: const Key('reviews.write'),
                      label: 'reviews.write'.tr(),
                      icon: Icons.edit_outlined,
                      expanded: true,
                      onPressed: () => _write(context, ref),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
