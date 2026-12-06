import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/providers/wishlist_provider.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/error_retry_view.dart';
import '../../shared/widgets/login_prompt.dart';
import '../../shared/widgets/paged_footer.dart';
import '../../shared/widgets/skeleton.dart';
import '../products/product_grid.dart';

/// Favourites grid (nav tab 3). Hearts remove, the card's "+" adds to cart.
/// Guests get a login prompt state.
class WishlistScreen extends ConsumerWidget {
  const WishlistScreen({super.key});

  static const _heroScope = 'wishlist';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(authProvider.select((u) => u?.userId));
    return Scaffold(
      appBar: AppBar(title: Text('wishlist.title'.tr())),
      body: userId == null
          ? KeyedSubtree(
              key: const Key('wishlist.guest'),
              child: EmptyState(
                icon: Icons.favorite_border_rounded,
                title: 'wishlist.guestTitle'.tr(),
                message: 'wishlist.guestHint'.tr(),
                actionLabel: 'auth.loginButton'.tr(),
                onAction: () => showLoginRequired(context),
              ),
            )
          : _Body(userId: userId),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.userId});

  final int userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(wishlistItemsProvider(userId));
    // An unfavourited card leaves the grid at once (and returns on rollback).
    final ids = ref.watch(wishlistIdsProvider).valueOrNull;
    final t = context.tokens;
    return async.when(
      loading: () => GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(VendoraTokens.screenPadding),
        gridDelegate: productGridDelegate,
        itemCount: 6,
        itemBuilder: (_, _) => const Skeleton(shape: SkeletonShape.productCard),
      ),
      error: (e, _) => ErrorRetryView(
        error: e,
        onRetry: () => ref.invalidate(wishlistItemsProvider(userId)),
      ),
      data: (s) {
        final items = ids == null
            ? s.items
            : s.items.where((i) => ids.contains(i.productId)).toList();
        if (items.isEmpty && !s.hasMore) {
          return EmptyState(
            icon: Icons.favorite_border_rounded,
            title: 'wishlist.empty'.tr(),
            message: 'wishlist.emptyHint'.tr(),
          );
        }
        return RefreshIndicator(
          color: t.primary,
          onRefresh: () async {
            ref.invalidate(wishlistItemsProvider(userId));
            await ref.read(wishlistItemsProvider(userId).future);
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.all(VendoraTokens.screenPadding),
                sliver: SliverGrid.builder(
                  gridDelegate: productGridDelegate,
                  itemCount: items.length,
                  itemBuilder: (_, i) => ProductTile(
                    key: ValueKey(items[i].productId),
                    product: items[i].toProduct(),
                    heroScope: WishlistScreen._heroScope,
                  ),
                ),
              ),
              if (s.hasMore)
                SliverToBoxAdapter(
                  child: PagedFooter(
                    key: ValueKey(s.nextPage),
                    hasError: s.loadMoreError != null,
                    onLoadMore: () => ref
                        .read(wishlistItemsProvider(userId).notifier)
                        .loadMore(),
                  ),
                ),
              SliverToBoxAdapter(
                child: SizedBox(height: floatingNavClearance(context)),
              ),
            ],
          ),
        );
      },
    );
  }
}
