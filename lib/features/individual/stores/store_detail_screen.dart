import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/store.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/sheets/store_review_sheet.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/error_retry_view.dart';
import '../../shared/widgets/login_prompt.dart';
import '../../shared/widgets/skeleton.dart';
import '../../shared/widgets/star_rating.dart';
import '../products/product_grid.dart';
import 'store_widgets.dart';
import 'stores_controller.dart';

enum _Tab { products, reviews }

/// Store page: name + overall rating, score breakdown (three bars), then a
/// Products / Reviews switch. Reviews can be written from here.
class StoreDetailScreen extends ConsumerStatefulWidget {
  const StoreDetailScreen({super.key, required this.storeId});

  final int storeId;

  @override
  ConsumerState<StoreDetailScreen> createState() => _StoreDetailScreenState();
}

class _StoreDetailScreenState extends ConsumerState<StoreDetailScreen> {
  _Tab _tab = _Tab.products;

  int get _id => widget.storeId;

  Future<void> _refresh() async {
    ref.invalidate(storeScoreProvider(_id));
    ref.invalidate(storeProductsProvider(_id));
    ref.invalidate(storeReviewsProvider(_id));
    try {
      ref.invalidate(storeProvider(_id));
      await ref.read(storeProvider(_id).future);
    } catch (_) {
      // The error is exposed through the AsyncValue.
    }
  }

  Future<void> _writeReview(Store store) async {
    if (ref.read(authProvider) == null) {
      showLoginRequired(context);
      return;
    }
    final done = await showStoreReviewSheet(
      context,
      storeId: store.id,
      storeName: store.name,
    );
    if (done == true) {
      ref.invalidate(storeScoreProvider(_id));
      ref.invalidate(storeReviewsProvider(_id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(storeProvider(_id));
    return Scaffold(
      appBar: AppBar(
        title: Text(store.valueOrNull?.name ?? 'stores.detailTitle'.tr()),
      ),
      body: store.when(
        loading: () => const _DetailSkeleton(),
        error: (e, _) => ErrorRetryView(
          error: e,
          onRetry: () => ref.invalidate(storeProvider(_id)),
        ),
        data: (s) => RefreshIndicator(
          color: context.tokens.primary,
          onRefresh: _refresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(child: _Header(store: s)),
              SliverToBoxAdapter(child: _ScoreBox(storeId: _id)),
              SliverToBoxAdapter(
                child: _Tabs(
                  storeId: _id,
                  selected: _tab,
                  onSelect: (t) => setState(() => _tab = t),
                ),
              ),
              if (_tab == _Tab.products)
                _ProductsSliver(storeId: _id)
              else
                _ReviewsSliver(storeId: _id, onWrite: () => _writeReview(s)),
              SliverToBoxAdapter(
                child: SizedBox(height: floatingNavClearance(context)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailSkeleton extends StatelessWidget {
  const _DetailSkeleton();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(VendoraTokens.screenPadding),
    child: Column(
      children: [
        Skeleton(shape: SkeletonShape.listTile),
        SizedBox(height: VendoraTokens.gridGap),
        Skeleton(shape: SkeletonShape.box, height: 110),
        SizedBox(height: VendoraTokens.gridGap),
        Skeleton(shape: SkeletonShape.listTile),
      ],
    ),
  );
}

class _Header extends StatelessWidget {
  const _Header({required this.store});

  final Store store;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        VendoraTokens.screenPadding,
        VendoraTokens.s8,
        VendoraTokens.screenPadding,
        0,
      ),
      child: Row(
        children: [
          StoreAvatar(id: store.id, initial: store.initial, size: 64),
          const SizedBox(width: VendoraTokens.s12),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                store.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge!.copyWith(color: t.fg),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Big overall number + stars + count, with a bar per rating dimension.
class _ScoreBox extends ConsumerWidget {
  const _ScoreBox({required this.storeId});

  final int storeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final score = ref.watch(storeScoreProvider(storeId));
    return Container(
      margin: const EdgeInsets.fromLTRB(
        VendoraTokens.screenPadding,
        VendoraTokens.s16,
        VendoraTokens.screenPadding,
        0,
      ),
      padding: const EdgeInsets.all(VendoraTokens.s16),
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(t.radiusCard),
      ),
      child: score.when(
        loading: () => const Skeleton(shape: SkeletonShape.box, height: 84),
        // Without a score the page still works: the box just disappears.
        error: (_, _) => Text(
          'stores.noReviewsYet'.tr(),
          style: tt.bodySmall!.copyWith(color: t.muted),
        ),
        data: (s) {
          if (!s.hasReviews) {
            return Text(
              'stores.noReviewsYet'.tr(),
              key: const Key('store.noScore'),
              style: tt.bodyMedium!.copyWith(color: t.muted),
            );
          }
          return Row(
            children: [
              Column(
                key: const Key('store.overall'),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    formatRating(context, s.overall),
                    style: tt.headlineMedium!.copyWith(
                      color: t.fg,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  StarRating(value: s.overall),
                  const SizedBox(height: VendoraTokens.s4),
                  Text(
                    reviewsCountText(s.totalReviews),
                    style: tt.labelSmall!.copyWith(color: t.muted),
                  ),
                ],
              ),
              const SizedBox(width: VendoraTokens.s20),
              Expanded(
                child: Column(
                  children: [
                    _Bar(
                      key: const Key('store.bar.delivery'),
                      label: 'stores.delivery'.tr(),
                      value: s.averageDelivery,
                    ),
                    _Bar(
                      key: const Key('store.bar.communication'),
                      label: 'stores.communication'.tr(),
                      value: s.averageCommunication,
                    ),
                    _Bar(
                      key: const Key('store.bar.packaging'),
                      label: 'stores.packaging'.tr(),
                      value: s.averagePackaging,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({super.key, required this.label, required this.value});

  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final style = Theme.of(
      context,
    ).textTheme.labelSmall!.copyWith(color: t.fg, fontWeight: FontWeight.w700);
    final text = formatRating(context, value);
    return Semantics(
      label: '$label $text',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: VendoraTokens.s4),
        child: Row(
          children: [
            SizedBox(
              width: 92,
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: style,
              ),
            ),
            Expanded(
              child: Container(
                height: 8,
                alignment: Alignment.centerLeft,
                decoration: BoxDecoration(
                  color: t.bg,
                  borderRadius: BorderRadius.circular(t.radiusPill),
                ),
                child: FractionallySizedBox(
                  widthFactor: (value / 5).clamp(0.0, 1.0),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: t.rating,
                      borderRadius: BorderRadius.circular(t.radiusPill),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: VendoraTokens.s8),
            Text(text, style: style),
          ],
        ),
      ),
    );
  }
}

class _Tabs extends ConsumerWidget {
  const _Tabs({
    required this.storeId,
    required this.selected,
    required this.onSelect,
  });

  final int storeId;
  final _Tab selected;
  final ValueChanged<_Tab> onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(storeScoreProvider(storeId)).valueOrNull;
    final reviewsLabel = count == null || !count.hasReviews
        ? 'stores.tabReviews'.tr()
        : 'stores.tabReviewsCount'.tr(
            namedArgs: {'n': '${count.totalReviews}'},
          );
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        VendoraTokens.screenPadding,
        VendoraTokens.s12,
        VendoraTokens.screenPadding,
        VendoraTokens.s8,
      ),
      child: Row(
        children: [
          Flexible(
            child: _TabPill(
              key: const Key('store.tab.products'),
              label: 'stores.tabProducts'.tr(),
              on: selected == _Tab.products,
              onTap: () => onSelect(_Tab.products),
            ),
          ),
          const SizedBox(width: VendoraTokens.s6),
          Flexible(
            child: _TabPill(
              key: const Key('store.tab.reviews'),
              label: reviewsLabel,
              on: selected == _Tab.reviews,
              onTap: () => onSelect(_Tab.reviews),
            ),
          ),
        ],
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    super.key,
    required this.label,
    required this.on,
    required this.onTap,
  });

  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      button: true,
      selected: on,
      excludeSemantics: true,
      label: label,
      child: Material(
        color: on ? t.fg : t.card,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: t.minTouch),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: VendoraTokens.s16,
              ),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelLarge!.copyWith(
                    color: on ? t.bg : t.muted,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Inline error / empty block for a tab.
Widget _tabMessage(Widget child) =>
    SliverToBoxAdapter(child: SizedBox(height: 260, child: child));

class _ProductsSliver extends ConsumerWidget {
  const _ProductsSliver({required this.storeId});

  final int storeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(storeProductsProvider(storeId));
    final notifier = ref.read(storeProductsProvider(storeId).notifier);
    return async.when(
      loading: () => SliverPadding(
        padding: const EdgeInsets.symmetric(
          horizontal: VendoraTokens.screenPadding,
        ),
        sliver: SliverGrid.builder(
          gridDelegate: productGridDelegate,
          itemCount: 4,
          itemBuilder: (_, _) =>
              const Skeleton(shape: SkeletonShape.productCard),
        ),
      ),
      error: (e, _) => _tabMessage(
        ErrorRetryView(
          error: e,
          onRetry: () => ref.invalidate(storeProductsProvider(storeId)),
        ),
      ),
      data: (s) => s.items.isEmpty
          ? _tabMessage(
              EmptyState(
                icon: Icons.inventory_2_outlined,
                title: 'stores.noProducts'.tr(),
              ),
            )
          : SliverMainAxisGroup(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: VendoraTokens.screenPadding,
                  ),
                  sliver: SliverGrid.builder(
                    gridDelegate: productGridDelegate,
                    itemCount: s.items.length,
                    itemBuilder: (context, i) => ProductTile(
                      product: s.items[i],
                      heroScope: 'store-$storeId',
                    ),
                  ),
                ),
                if (s.hasMore)
                  SliverToBoxAdapter(
                    child: PagedFooter(
                      key: ValueKey(s.nextPage),
                      loadMoreError: s.loadMoreError,
                      onLoadMore: notifier.loadMore,
                    ),
                  ),
              ],
            ),
    );
  }
}

class _ReviewsSliver extends ConsumerWidget {
  const _ReviewsSliver({required this.storeId, required this.onWrite});

  final int storeId;
  final VoidCallback onWrite;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(storeReviewsProvider(storeId));
    final notifier = ref.read(storeReviewsProvider(storeId).notifier);
    final write = Padding(
      padding: const EdgeInsets.fromLTRB(
        VendoraTokens.screenPadding,
        0,
        VendoraTokens.screenPadding,
        VendoraTokens.s12,
      ),
      child: AppButton(
        key: const Key('store.writeReview'),
        label: 'stores.writeReview'.tr(),
        icon: Icons.edit_outlined,
        variant: AppButtonVariant.secondary,
        expanded: true,
        onPressed: onWrite,
      ),
    );
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(child: write),
        async.when(
          loading: () => SliverList.separated(
            itemCount: 3,
            separatorBuilder: (_, _) =>
                const SizedBox(height: VendoraTokens.gridGap),
            itemBuilder: (_, _) => const Padding(
              padding: EdgeInsets.symmetric(
                horizontal: VendoraTokens.screenPadding,
              ),
              child: Skeleton(shape: SkeletonShape.listTile),
            ),
          ),
          error: (e, _) => _tabMessage(
            ErrorRetryView(
              error: e,
              onRetry: () => ref.invalidate(storeReviewsProvider(storeId)),
            ),
          ),
          data: (s) => s.items.isEmpty
              ? _tabMessage(
                  EmptyState(
                    icon: Icons.rate_review_outlined,
                    title: 'stores.noReviewsTitle'.tr(),
                    message: 'stores.noReviewsHint'.tr(),
                  ),
                )
              : SliverMainAxisGroup(
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: VendoraTokens.screenPadding,
                      ),
                      sliver: SliverList.separated(
                        itemCount: s.items.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: VendoraTokens.gridGap),
                        itemBuilder: (_, i) => _ReviewTile(review: s.items[i]),
                      ),
                    ),
                    if (s.hasMore)
                      SliverToBoxAdapter(
                        child: PagedFooter(
                          key: ValueKey(s.nextPage),
                          loadMoreError: s.loadMoreError,
                          onLoadMore: notifier.loadMore,
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({required this.review});

  final StoreReview review;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final locale = Localizations.maybeLocaleOf(context)?.toString() ?? 'en';
    final date = review.createdAt == null
        ? null
        : DateFormat.yMMMd(locale).format(review.createdAt!);
    final comment = review.commentText?.trim() ?? '';
    return Container(
      key: Key('store.review.${review.id}'),
      padding: const EdgeInsets.all(VendoraTokens.s16),
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(t.radiusCard),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  review.reviewerName.isEmpty
                      ? 'stores.anonymous'.tr()
                      : review.reviewerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.labelLarge!.copyWith(color: t.fg),
                ),
              ),
              if (date != null)
                Text(date, style: tt.labelSmall!.copyWith(color: t.muted)),
            ],
          ),
          const SizedBox(height: VendoraTokens.s4),
          StarRating(value: review.averageRating),
          if (comment.isNotEmpty) ...[
            const SizedBox(height: VendoraTokens.s6),
            Text(comment, style: tt.bodyMedium!.copyWith(color: t.fg)),
          ],
          const SizedBox(height: VendoraTokens.s6),
          Text(
            'stores.reviewBreakdown'.tr(
              namedArgs: {
                'd': '${review.deliveryRating}',
                'c': '${review.communicationRating}',
                'p': '${review.packagingRating}',
              },
            ),
            style: tt.labelSmall!.copyWith(color: t.muted),
          ),
        ],
      ),
    );
  }
}
