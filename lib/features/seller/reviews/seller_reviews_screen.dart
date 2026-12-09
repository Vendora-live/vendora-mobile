import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/motion.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/providers/paged_list_notifier.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/error_retry_view.dart';
import '../../shared/widgets/paged_footer.dart';
import '../../shared/widgets/skeleton.dart';
import '../../shared/widgets/staggered_entrance.dart';
import '../../shared/widgets/star_rating.dart';
import '../questions/segmented_tabs.dart';
import 'seller_reviews_provider.dart';

/// Read-only reviews: Product reviews / Store reviews tabs
/// (`/seller/reviews?tab=`). No reply, no delete.
class SellerReviewsScreen extends ConsumerStatefulWidget {
  const SellerReviewsScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  ConsumerState<SellerReviewsScreen> createState() =>
      _SellerReviewsScreenState();
}

class _SellerReviewsScreenState extends ConsumerState<SellerReviewsScreen> {
  late int _tab = widget.initialTab.clamp(0, 1);

  @override
  Widget build(BuildContext context) {
    final storeId = ref.watch(authProvider.select((u) => u!.storeId!));
    // Both are watched so switching tabs does not drop the loaded pages.
    final product = ref.watch(sellerProductReviewsProvider(storeId));
    final store = ref.watch(sellerStoreReviewsProvider(storeId));
    final score = ref.watch(sellerStoreScoreProvider(storeId));
    final productNotifier = ref.read(
      sellerProductReviewsProvider(storeId).notifier,
    );

    final _Tab body = _tab == 0
        ? _Tab(
            state: product.whenData(
              (s) => PagedState<_Row>(
                items: [
                  for (final r in s.items)
                    _Row(
                      id: 'p${r.id}',
                      name: r.reviewerName,
                      stars: r.starRating.toDouble(),
                      comment: r.commentText,
                      date: r.createdAt,
                      productName: r.productName,
                    ),
                ],
                nextPage: s.nextPage,
                hasMore: s.hasMore,
                isLoadingMore: s.isLoadingMore,
                loadMoreError: s.loadMoreError,
              ),
            ),
            header:
                product.valueOrNull == null ||
                    product.valueOrNull!.items.isEmpty
                ? null
                : _Header(
                    label: 'seller.reviews.avgProduct'.tr(),
                    rating: _average(
                      product.value!.items.map((r) => r.starRating.toDouble()),
                    ),
                    count: productNotifier.total,
                  ),
            onRetry: () =>
                ref.invalidate(sellerProductReviewsProvider(storeId)),
            onLoadMore: () => ref
                .read(sellerProductReviewsProvider(storeId).notifier)
                .loadMore(),
          )
        : _Tab(
            state: store.whenData(
              (s) => PagedState<_Row>(
                items: [
                  for (final r in s.items)
                    _Row(
                      id: 's${r.id}',
                      name: r.reviewerName,
                      stars: r.averageRating,
                      comment: r.commentText,
                      date: r.createdAt,
                    ),
                ],
                nextPage: s.nextPage,
                hasMore: s.hasMore,
                isLoadingMore: s.isLoadingMore,
                loadMoreError: s.loadMoreError,
              ),
            ),
            // A failing score only hides the header, never the reviews.
            header: score.valueOrNull == null || !score.value!.hasReviews
                ? null
                : _Header(
                    label: 'seller.reviews.avgStore'.tr(),
                    rating: score.value!.overall,
                    count: score.value!.totalReviews,
                  ),
            onRetry: () => ref.invalidate(sellerStoreReviewsProvider(storeId)),
            onLoadMore: () => ref
                .read(sellerStoreReviewsProvider(storeId).notifier)
                .loadMore(),
          );

    return Scaffold(
      appBar: AppBar(title: Text('seller.reviews.title'.tr())),
      body: Column(
        children: [
          SegmentedTabs(
            labels: [
              'seller.reviews.product'.tr(),
              'seller.reviews.store'.tr(),
            ],
            selected: _tab,
            onChanged: (i) => setState(() => _tab = i),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: reduceMotion(context)
                  ? Duration.zero
                  : VendoraTokens.durBase,
              child: KeyedSubtree(key: ValueKey(_tab), child: body),
            ),
          ),
        ],
      ),
    );
  }

  static double _average(Iterable<double> values) =>
      values.isEmpty ? 0 : values.reduce((a, b) => a + b) / values.length;
}

class _Row {
  const _Row({
    required this.id,
    required this.name,
    required this.stars,
    this.comment,
    this.date,
    this.productName,
  });

  final String id;
  final String name;
  final double stars;
  final String? comment;
  final DateTime? date;
  final String? productName;
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.state,
    required this.header,
    required this.onRetry,
    required this.onLoadMore,
  });

  final AsyncValue<PagedState<_Row>> state;
  final Widget? header;
  final VoidCallback onRetry;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) => state.when(
    loading: () => ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(VendoraTokens.screenPadding),
      itemCount: 4,
      separatorBuilder: (_, _) => const SizedBox(height: VendoraTokens.gridGap),
      itemBuilder: (_, _) => const Skeleton(shape: SkeletonShape.listTile),
    ),
    error: (e, _) => ErrorRetryView(error: e, onRetry: onRetry),
    data: (s) {
      if (s.items.isEmpty) {
        return EmptyState(
          icon: Icons.star_outline_rounded,
          title: 'seller.reviews.empty'.tr(),
          message: 'seller.reviews.emptySub'.tr(),
        );
      }
      final headerCount = header == null ? 0 : 1;
      return StaggerScope(
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(
            VendoraTokens.screenPadding,
            VendoraTokens.s4,
            VendoraTokens.screenPadding,
            VendoraTokens.screenPadding,
          ),
          itemCount: headerCount + s.items.length + 1,
          separatorBuilder: (_, _) =>
              const SizedBox(height: VendoraTokens.gridGap),
          itemBuilder: (context, i) {
            if (header != null && i == 0) return header!;
            final index = i - headerCount;
            if (index == s.items.length) {
              return s.hasMore
                  ? PagedFooter(
                      key: ValueKey(s.nextPage),
                      onLoadMore: onLoadMore,
                      hasError: s.loadMoreError != null,
                    )
                  : const _ReadOnlyNote();
            }
            return staggerFirst(
              index: index,
              id: s.items[index].id,
              variant: StaggerVariant.list,
              child: _ReviewCard(row: s.items[index]),
            );
          },
        ),
      );
    },
  );
}

class _Header extends StatelessWidget {
  const _Header({
    required this.label,
    required this.rating,
    required this.count,
  });

  final String label;
  final double rating;
  final int count;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(VendoraTokens.s16),
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(t.radiusCard),
        boxShadow: t.cardShadow,
      ),
      child: Row(
        children: [
          ExcludeSemantics(
            child: Icon(Icons.star_rounded, size: 36, color: t.rating),
          ),
          const SizedBox(width: VendoraTokens.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${rating.toStringAsFixed(1)} / 5',
                  style: tt.titleLarge!.copyWith(color: t.fg),
                ),
                Text(
                  '$label · ${'seller.reviews.count'.tr(args: ['$count'])}',
                  style: tt.bodySmall!.copyWith(color: t.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.row});

  final _Row row;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final locale = Localizations.maybeLocaleOf(context)?.toString() ?? 'en';
    final date = row.date == null
        ? null
        : DateFormat.yMMMd(locale).format(row.date!);
    final comment = row.comment;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(VendoraTokens.s16),
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(t.radiusCard),
        boxShadow: t.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StarRating(value: row.stars, size: 16),
              const Spacer(),
              if (date != null)
                Text(date, style: tt.bodySmall!.copyWith(color: t.muted)),
            ],
          ),
          if (row.productName?.trim().isNotEmpty ?? false) ...[
            const SizedBox(height: VendoraTokens.s6),
            Text(
              row.productName!.trim(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: tt.titleSmall!.copyWith(color: t.fg),
            ),
          ],
          const SizedBox(height: VendoraTokens.s6),
          Text(
            row.name,
            style: tt.labelLarge!.copyWith(
              color: t.fg,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (comment != null && comment.isNotEmpty) ...[
            const SizedBox(height: VendoraTokens.s6),
            Text(comment, style: tt.bodyMedium!.copyWith(color: t.fg)),
          ],
        ],
      ),
    );
  }
}

class _ReadOnlyNote extends StatelessWidget {
  const _ReadOnlyNote();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: VendoraTokens.s8),
      child: Row(
        children: [
          ExcludeSemantics(
            child: Icon(Icons.info_outline_rounded, size: 16, color: t.muted),
          ),
          const SizedBox(width: VendoraTokens.s6),
          Expanded(
            child: Text(
              'seller.reviews.readOnly'.tr(),
              style: Theme.of(
                context,
              ).textTheme.bodySmall!.copyWith(color: t.muted),
            ),
          ),
        ],
      ),
    );
  }
}
