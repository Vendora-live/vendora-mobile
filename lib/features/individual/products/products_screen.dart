import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/api/app_exception.dart';
import '../../../core/models/product.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/category_images.dart';
import 'products_controller.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/providers/cart_provider.dart';
import '../../shared/widgets/error_retry_view.dart';
import '../../shared/widgets/login_prompt.dart';

// Web'de mouse drag scroll için global behavior
class _DragScrollBehavior extends MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
      };
}

class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key});

  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen> {
  late final TextEditingController _searchCtrl;

  @override
  void initState() {
    super.initState();
    _searchCtrl = TextEditingController(
        text: ref.read(productListProvider.notifier).search);
    if (ref.read(authProvider) != null) {
      ref.read(cartProvider.notifier).load();
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchSubmit() =>
      ref.read(productListProvider.notifier).setSearch(_searchCtrl.text);

  void _selectCategory(int? id) =>
      ref.read(productListProvider.notifier).selectCategory(id);

  // Item-index trigger: independent of scroll events, reliable on web.
  void _checkLoadMore(ProductListState s, int index) {
    if (!s.isLoadingMore &&
        s.hasMore &&
        s.loadMoreError == null &&
        index >= s.products.length - 6) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(productListProvider.notifier).loadMore();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cartCount = ref.watch(cartItemCountProvider);
    final listAsync = ref.watch(productListProvider);
    ref.listen<AsyncValue<ProductListState>>(productListProvider, (prev, next) {
      final err = next.valueOrNull?.refreshError;
      if (err != null && err != prev?.valueOrNull?.refreshError) {
        final ex = AppException.from(err);
        final msg = ex is ValidationException && ex.message != null
            ? ex.message!
            : ex.messageKey.tr();
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(msg)));
      }
    });
    final categories = ref.watch(categoriesProvider).valueOrNull ?? const [];
    final selectedCategoryId =
        ref.read(productListProvider.notifier).selectedCategoryId;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        titleSpacing: 16,
        title: const Text(
          'Vendora',
          style: TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w800,
            fontSize: 22,
            letterSpacing: -0.5,
          ),
        ),
        actions: [
          IconButton(
            icon: Badge(
              isLabelVisible: cartCount > 0,
              label: Text('$cartCount',
                  style: const TextStyle(fontSize: 10, color: Colors.white)),
              backgroundColor: AppColors.primary,
              child: const Icon(Icons.shopping_bag_outlined),
            ),
            onPressed: () {
              if (ref.read(authProvider) == null) {
                showLoginRequired(context);
                return;
              }
              context.go('/individual/cart');
            },
          ),
          const SizedBox(width: 4),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              controller: _searchCtrl,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _onSearchSubmit(),
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'products.search'.tr(),
                prefixIcon: GestureDetector(
                  onTap: _onSearchSubmit,
                  child: const Icon(Icons.search_rounded, size: 20),
                ),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.cancel_rounded, size: 18),
                        onPressed: () {
                          _searchCtrl.clear();
                          _onSearchSubmit();
                        },
                      )
                    : null,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          // Kategori şeridi — mouse drag etkin
          if (categories.isNotEmpty)
            SizedBox(
              height: 88,
              child: ScrollConfiguration(
                behavior: _DragScrollBehavior(),
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 8),
                  itemCount: categories.length + 1,
                  itemBuilder: (context, i) {
                    if (i == 0) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _CatChip(
                          label: 'products.all'.tr(),
                          imagePath: null,
                          selected: selectedCategoryId == null,
                          onTap: () => _selectCategory(null),
                        ),
                      );
                    }
                    final cat = categories[i - 1];
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _CatChip(
                        label: cat.name,
                        imagePath: CategoryImages.forName(cat.name),
                        selected: selectedCategoryId == cat.id,
                        onTap: () => _selectCategory(cat.id),
                      ),
                    );
                  },
                ),
              ),
            ),

          // Ürün grid
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () =>
                  ref.read(productListProvider.notifier).refresh(),
              child: Stack(
                children: [
                  Positioned.fill(child: _buildBody(listAsync)),
                  if (listAsync.valueOrNull?.isRefreshing ?? false)
                    const Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: LinearProgressIndicator(minHeight: 2),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static const _gridDelegate = SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: 2,
    childAspectRatio: 0.70,
    crossAxisSpacing: 10,
    mainAxisSpacing: 10,
  );

  Widget _buildBody(AsyncValue<ProductListState> async) {
    final s = async.valueOrNull;
    if (s == null) {
      if (async.hasError) {
        // Scrollable so pull-to-refresh also works from the error state.
        return LayoutBuilder(
          builder: (context, c) => SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: SizedBox(
              height: c.maxHeight,
              child: ErrorRetryView(
                error: async.error!,
                onRetry: () =>
                    ref.read(productListProvider.notifier).refresh(),
              ),
            ),
          ),
        );
      }
      return GridView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        gridDelegate: _gridDelegate,
        itemCount: 6,
        itemBuilder: (_, _) => _SkeletonCard(),
      );
    }

    if (s.products.isEmpty) {
      return ListView(
        children: [
          SizedBox(
            height: MediaQuery.of(context).size.height * 0.45,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.search_off_rounded,
                      size: 64,
                      color: Theme.of(context)
                          .colorScheme
                          .surfaceContainerHighest),
                  const SizedBox(height: 12),
                  Text('products.noProducts'.tr(),
                      style: const TextStyle(
                          color: AppColors.textSecondary)),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          sliver: SliverGrid.builder(
            gridDelegate: _gridDelegate,
            itemCount: s.products.length + (s.isLoadingMore ? 2 : 0),
            itemBuilder: (context, i) {
              if (i >= s.products.length) return _SkeletonCard();
              _checkLoadMore(s, i);
              return _ProductCard(product: s.products[i]);
            },
          ),
        ),
        if (s.loadMoreError != null)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                children: [
                  Text(
                    AppException.from(s.loadMoreError!).messageKey.tr(),
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48)),
                    onPressed: () =>
                        ref.read(productListProvider.notifier).loadMore(),
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text('common.retry'.tr()),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

// ─── Skeleton yükleme kartı ──────────────────────────────────────────────────

class _SkeletonCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Expanded(
            flex: 6,
            child: Container(color: scheme.surfaceContainerHighest),
          ),
          Expanded(
            flex: 4,
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Container(
                    height: 10,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  Container(
                    height: 10,
                    width: 60,
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Kategori chip ────────────────────────────────────────────────────────────

class _CatChip extends StatelessWidget {
  final String  label;
  final String? imagePath;
  final bool    selected;
  final VoidCallback onTap;

  const _CatChip({
    required this.label,
    required this.imagePath,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 68,
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primaryLight
              : Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primary : Colors.transparent,
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: imagePath != null
                  ? Image.asset(
                      imagePath!,
                      width: 34,
                      height: 34,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Icon(
                        Icons.category_rounded,
                        size: 26,
                        color: AppColors.textMuted,
                      ),
                    )
                  : Icon(
                      Icons.apps_rounded,
                      size: 26,
                      color: selected
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 9,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected
                    ? AppColors.primary
                    : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Ürün kartı ───────────────────────────────────────────────────────────────

class _ProductCard extends ConsumerWidget {
  final Product product;
  const _ProductCard({required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;

    return GestureDetector(
      onTap: () => context.push('/individual/products/${product.id}'),
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.07),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 6, child: _productImage(product, scheme)),
            Expanded(
              flex: 4,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontWeight: FontWeight.w500,
                          fontSize: 12,
                          height: 1.3),
                    ),
                    if (product.averageRating != null)
                      Row(
                        children: [
                          const Icon(Icons.star_rounded,
                              color: Color(0xFFFACC15), size: 12),
                          const SizedBox(width: 2),
                          Text(
                            product.averageRating!.toStringAsFixed(1),
                            style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w500),
                          ),
                          if (product.reviewCount != null) ...[
                            const SizedBox(width: 2),
                            Text('(${product.reviewCount})',
                                style: const TextStyle(
                                    fontSize: 10,
                                    color: AppColors.textMuted)),
                          ],
                        ],
                      ),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '₺${product.unitPrice.toStringAsFixed(2)}',
                            style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                                fontSize: 14),
                          ),
                        ),
                        _AddToCartBtn(product: product),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _productImage(Product p, ColorScheme scheme) {
    final fallbackAsset = CategoryImages.forName(p.categoryName);
    final url = p.primaryImageUrl;

    if (url != null && url.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: url,
        fit: BoxFit.cover,
        width: double.infinity,
        placeholder: (_, _) => Container(
          color: scheme.surfaceContainerHighest,
          child: const Center(
              child: CircularProgressIndicator(strokeWidth: 2)),
        ),
        errorWidget: (_, _, _) => _fallback(fallbackAsset, scheme),
      );
    }
    return _fallback(fallbackAsset, scheme);
  }

  Widget _fallback(String? assetPath, ColorScheme scheme) {
    if (assetPath != null) {
      return Image.asset(assetPath,
          fit: BoxFit.cover,
          width: double.infinity,
          errorBuilder: (_, _, _) => _placeholder(scheme));
    }
    return _placeholder(scheme);
  }

  Widget _placeholder(ColorScheme scheme) => Container(
        color: scheme.surfaceContainerHighest,
        child: const Center(
          child: Icon(Icons.image_not_supported_rounded,
              size: 36, color: AppColors.textMuted),
        ),
      );
}

// ─── Sepete ekle butonu ───────────────────────────────────────────────────────

class _AddToCartBtn extends ConsumerStatefulWidget {
  final Product product;
  const _AddToCartBtn({required this.product});

  @override
  ConsumerState<_AddToCartBtn> createState() => _AddToCartBtnState();
}

class _AddToCartBtnState extends ConsumerState<_AddToCartBtn> {
  bool _loading = false;

  @override
  Widget build(BuildContext context) {
    final canAdd = widget.product.stockQuantity > 0 && !_loading;
    return GestureDetector(
      onTap: canAdd
          ? () async {
              if (ref.read(authProvider) == null) {
                showLoginRequired(context);
                return;
              }
              setState(() => _loading = true);
              try {
                await ref
                    .read(cartProvider.notifier)
                    .addItem(widget.product.id, 1);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text('cart.added'.tr()),
                    duration: const Duration(seconds: 1),
                  ));
                }
              } catch (_) {
              } finally {
                if (mounted) setState(() => _loading = false);
              }
            }
          : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: canAdd ? AppColors.primary : AppColors.textMuted,
          borderRadius: BorderRadius.circular(8),
        ),
        child: _loading
            ? const Center(
                child: SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                ),
              )
            : const Icon(Icons.add_rounded, color: Colors.white, size: 18),
      ),
    );
  }
}
