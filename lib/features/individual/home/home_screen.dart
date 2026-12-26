import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/models/category.dart';
import '../../../core/models/product.dart';
import '../../../core/models/store.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../shared/notifications/notification_bell.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/providers/profile_provider.dart';
import '../../shared/providers/cart_provider.dart';
import '../../shared/widgets/category_tile.dart';
import '../../shared/widgets/error_retry_view.dart';
import '../../shared/widgets/product_card.dart';
import '../../shared/widgets/promo_banner.dart';
import '../../shared/widgets/promo_carousel.dart';
import '../../shared/widgets/section_header.dart';
import '../../shared/widgets/skeleton.dart';
import '../../shared/widgets/staggered_entrance.dart';
import '../products/product_grid.dart';
import '../products/products_controller.dart';
import '../stores/store_widgets.dart';
import '../stores/stores_controller.dart';
import 'category_icons.dart';
import 'recently_viewed.dart';

const _railCount = 8;
const _storeRailCount = 8;
const _gridScope = 'home-grid';
const _railScope = 'home-rail';
const _recentScope = 'home-recent';

/// Explore home: search, categories, promo, "new" rail and "for you" grid.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    if (ref.read(authProvider) != null) {
      ref.read(cartProvider.notifier).load();
    }
  }

  Future<void> _refresh() async {
    ref.invalidate(categoriesProvider);
    await ref.read(homeProductListProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(homeProductListProvider);
    final categories = ref.watch(categoriesProvider).valueOrNull ?? const [];
    final s = async.valueOrNull;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: s == null && async.hasError
              // Scrollable so pull-to-refresh also works from the error state.
              ? LayoutBuilder(
                  builder: (context, c) => SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: SizedBox(
                      height: c.maxHeight,
                      child: ErrorRetryView(
                        error: async.error!,
                        onRetry: () => ref
                            .read(homeProductListProvider.notifier)
                            .refresh(),
                      ),
                    ),
                  ),
                )
              : _content(context, s, categories),
        ),
      ),
    );
  }

  Widget _content(
    BuildContext context,
    ProductListState? s,
    List<Category> categories,
  ) {
    final loading = s == null;
    return StaggerScope(
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          const SliverPadding(
            padding: EdgeInsets.fromLTRB(
              VendoraTokens.screenPadding + VendoraTokens.s4,
              VendoraTokens.s8,
              VendoraTokens.screenPadding + VendoraTokens.s4,
              0,
            ),
            sliver: SliverToBoxAdapter(child: _SignedInGreeting()),
          ),
          const SliverPadding(
            padding: EdgeInsets.fromLTRB(
              VendoraTokens.screenPadding,
              VendoraTokens.s12,
              VendoraTokens.screenPadding,
              0,
            ),
            sliver: SliverToBoxAdapter(child: _SearchBar()),
          ),
          if (categories.isNotEmpty)
            SliverToBoxAdapter(child: _CategoryRow(categories: categories)),
          SliverPadding(
            // The carousel pages carry their own 4dp gap.
            padding: const EdgeInsets.symmetric(
              horizontal: VendoraTokens.screenPadding - VendoraTokens.s4,
            ),
            sliver: SliverToBoxAdapter(
              child: PromoCarousel(
                slides: [
                  PromoSlide(
                    title: 'home.promoTitle'.tr(),
                    subtitle: 'home.promoSubtitle'.tr(),
                    icon: Icons.local_offer_rounded,
                  ),
                  PromoSlide(
                    title: 'home.promo2Title'.tr(),
                    subtitle: 'home.promo2Subtitle'.tr(),
                    icon: Icons.storefront_rounded,
                    tone: PromoTone.soft,
                  ),
                  PromoSlide(
                    title: 'home.promo3Title'.tr(),
                    subtitle: 'home.promo3Subtitle'.tr(),
                    icon: Icons.verified_user_rounded,
                    tone: PromoTone.deep,
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              VendoraTokens.screenPadding,
              VendoraTokens.s20,
              VendoraTokens.screenPadding,
              VendoraTokens.s8,
            ),
            sliver: SliverToBoxAdapter(
              child: SectionHeader(title: 'home.newArrivals'.tr()),
            ),
          ),
          SliverToBoxAdapter(child: _Rail(products: s?.products)),
          const SliverToBoxAdapter(child: _StoresSection()),
          const SliverToBoxAdapter(child: _RecentlyViewedSection()),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              VendoraTokens.screenPadding,
              VendoraTokens.s20,
              VendoraTokens.screenPadding,
              VendoraTokens.s8,
            ),
            sliver: SliverToBoxAdapter(
              child: SectionHeader(
                title: 'home.forYou'.tr(),
                actionLabel: 'products.all'.tr(),
                onAction: () => context.push('/individual/products'),
              ),
            ),
          ),
          // First "for you" item: wide featured card spanning both columns.
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              VendoraTokens.screenPadding,
              0,
              VendoraTokens.screenPadding,
              VendoraTokens.gridGap,
            ),
            sliver: SliverToBoxAdapter(
              child: loading
                  ? Skeleton(
                      shape: SkeletonShape.box,
                      height: context.tokens.featuredCardHeight,
                    )
                  : s.products.isEmpty
                  ? null
                  : staggerFirst(
                      index: 0,
                      id: 'grid-${s.products.first.id}',
                      child: ProductTile(
                        product: s.products.first,
                        variant: ProductCardVariant.featured,
                        heroScope: _gridScope,
                      ),
                    ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              VendoraTokens.screenPadding,
              0,
              VendoraTokens.screenPadding,
              floatingNavClearance(context),
            ),
            sliver: SliverGrid.builder(
              gridDelegate: productGridDelegate,
              itemCount: loading
                  ? 4
                  : (s.products.length - 1).clamp(0, s.products.length) +
                        (s.isLoadingMore ? 2 : 0),
              itemBuilder: (context, i) {
                // Grid item i is product i + 1 (product 0 is the featured card).
                if (loading || i + 1 >= s.products.length) {
                  return const Skeleton(shape: SkeletonShape.productCard);
                }
                scheduleLoadMore(ref, homeProductListProvider, s, i + 1);
                final p = s.products[i + 1];
                return staggerFirst(
                  index: i + 1,
                  id: 'grid-${p.id}',
                  child: ProductTile(product: p, heroScope: _gridScope),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// "Hello" label + title; round avatar initial on the right when signed in.
/// Uses the first name; accounts without one fall back to the e-mail name.
class _SignedInGreeting extends ConsumerWidget {
  const _SignedInGreeting();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider);
    final first = ref.watch(myProfileProvider).valueOrNull?.firstName?.trim();
    return HomeGreeting(
      key: const Key('home.greeting'),
      signedIn: user != null,
      name: first != null && first.isNotEmpty
          ? first
          : user?.email.split('@').first ?? '',
    );
  }
}

class HomeGreeting extends StatelessWidget {
  const HomeGreeting({super.key, required this.name, required this.signedIn});
  final String name;
  final bool signedIn;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final label = name.isEmpty
        ? 'home.hello'.tr()
        : 'home.helloNamed'.tr(namedArgs: {'name': name});
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: tt.labelMedium),
              Text(
                'home.title'.tr(),
                style: tt.headlineSmall!.copyWith(color: t.fg),
              ),
            ],
          ),
        ),
        if (signedIn) ...[
          const NotificationBell(location: '/individual/notifications'),
          const SizedBox(width: VendoraTokens.s4),
          Container(
            key: const Key('home.avatar'),
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: t.soft, shape: BoxShape.circle),
            child: Text(
              name.isEmpty ? '?' : name[0].toUpperCase(),
              style: tt.titleSmall!.copyWith(color: t.softFg),
            ),
          ),
        ],
      ],
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final hint = 'products.search'.tr();
    return Semantics(
      button: true,
      label: hint,
      child: ExcludeSemantics(
        child: InkWell(
          key: const Key('home.search'),
          borderRadius: BorderRadius.circular(t.radiusPill),
          onTap: () => context.push('/individual/products?focus=true'),
          child: SizedBox(
            height: t.minTouch,
            child: Center(
              child: Container(
                height: t.searchBarHeight,
                padding: const EdgeInsets.symmetric(
                  horizontal: VendoraTokens.s16,
                ),
                decoration: BoxDecoration(
                  color: t.card,
                  borderRadius: BorderRadius.circular(t.radiusPill),
                  boxShadow: t.cardShadow,
                ),
                child: Row(
                  children: [
                    Icon(Icons.search_rounded, size: 20, color: t.muted),
                    const SizedBox(width: VendoraTokens.s8),
                    Expanded(
                      child: Text(
                        hint,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tt.bodySmall!.copyWith(color: t.muted),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.categories});

  final List<Category> categories;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 100,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(
        horizontal: VendoraTokens.screenPadding,
        vertical: VendoraTokens.s12,
      ),
      itemCount: categories.length,
      separatorBuilder: (_, _) => const SizedBox(width: VendoraTokens.s12),
      itemBuilder: (context, i) {
        final c = categories[i];
        return staggerFirst(
          index: i,
          id: 'cat-${c.id}',
          child: CategoryTile(
            index: i,
            icon: categoryIconFor(c.name),
            label: c.name,
            onTap: () =>
                context.push('/individual/products?categoryId=${c.id}'),
          ),
        );
      },
    ),
  );
}

class _Rail extends StatelessWidget {
  const _Rail({
    required this.products,
    this.heroScope = _railScope,
    this.limit = _railCount,
  });

  final List<Product>? products;

  /// Distinct per rail, so a product shown in two rails has unique heroes.
  final String heroScope;
  final int limit;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final list = products?.take(limit).toList();
    return SizedBox(
      // Image + 2-line name + "★ 4.5 (6)" row + price.
      height: t.railCardImage + 100,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: VendoraTokens.screenPadding,
        ),
        itemCount: list?.length ?? 4,
        separatorBuilder: (_, _) =>
            const SizedBox(width: VendoraTokens.gridGap),
        itemBuilder: (context, i) => list == null
            ? const Skeleton(shape: SkeletonShape.railCard)
            : staggerFirst(
                index: i,
                id: '$heroScope-${list[i].id}',
                child: ProductTile(
                  product: list[i],
                  variant: ProductCardVariant.rail,
                  heroScope: heroScope,
                ),
              ),
      ),
    );
  }
}

/// "Recently viewed" rail (device-local, newest first, see
/// [recentlyViewedProvider]). Hidden until something was viewed.
class _RecentlyViewedSection extends ConsumerWidget {
  const _RecentlyViewedSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(recentlyViewedProvider).valueOrNull;
    if (products == null || products.isEmpty) return const SizedBox.shrink();
    return Column(
      key: const Key('home.recent'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            VendoraTokens.screenPadding,
            VendoraTokens.s20,
            VendoraTokens.screenPadding,
            VendoraTokens.s8,
          ),
          child: SectionHeader(title: 'home.recent'.tr()),
        ),
        _Rail(
          products: products,
          heroScope: _recentScope,
          limit: recentlyViewedMax,
        ),
      ],
    );
  }
}

/// "Stores" rail: avatar + name per store (no score requests from home).
/// Hidden when the stores fail to load or there are none.
class _StoresSection extends ConsumerWidget {
  const _StoresSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(storeListProvider);
    final stores = async.valueOrNull?.items;
    if (stores != null && stores.isEmpty) return const SizedBox.shrink();
    if (stores == null && async.hasError) return const SizedBox.shrink();
    return Column(
      key: stores == null ? null : const Key('home.stores'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            VendoraTokens.screenPadding,
            VendoraTokens.s20,
            VendoraTokens.screenPadding,
            VendoraTokens.s8,
          ),
          child: SectionHeader(
            title: 'home.stores'.tr(),
            actionLabel: stores == null ? null : 'products.all'.tr(),
            onAction: () => context.push('/individual/stores'),
          ),
        ),
        SizedBox(
          key: stores == null ? const Key('home.stores.loading') : null,
          height: _storeTileHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: VendoraTokens.screenPadding,
            ),
            itemCount: stores == null
                ? 3
                : stores.length.clamp(0, _storeRailCount),
            separatorBuilder: (_, _) =>
                const SizedBox(width: VendoraTokens.gridGap),
            itemBuilder: (context, i) => stores == null
                ? const Skeleton(shape: SkeletonShape.box, width: 150)
                : _StoreChip(store: stores[i]),
          ),
        ),
      ],
    );
  }
}

const double _storeTileHeight = 72;

class _StoreChip extends StatelessWidget {
  const _StoreChip({required this.store});

  final Store store;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Material(
      key: Key('home.store.${store.id}'),
      color: t.card,
      borderRadius: BorderRadius.circular(t.radiusCard),
      child: InkWell(
        borderRadius: BorderRadius.circular(t.radiusCard),
        onTap: () => context.push('/individual/stores/${store.id}'),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: 150,
            maxWidth: 200,
            minHeight: t.minTouch,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: VendoraTokens.s12,
              vertical: VendoraTokens.s10,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                StoreAvatar(id: store.id, initial: store.initial, size: 44),
                const SizedBox(width: VendoraTokens.s10),
                Flexible(
                  child: Text(
                    store.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(
                      context,
                    ).textTheme.titleSmall!.copyWith(color: t.fg),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
