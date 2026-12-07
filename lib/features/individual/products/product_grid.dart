import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/api/app_exception.dart';
import '../../../core/models/product.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../../core/utils/category_images.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/providers/cart_provider.dart';
import '../../shared/providers/wishlist_provider.dart';
import '../../shared/widgets/login_prompt.dart';
import '../../shared/widgets/product_card.dart';
import 'products_controller.dart';

/// 2-column grid shared by the Explore home and the product list.
const productGridDelegate = SliverGridDelegateWithFixedCrossAxisCount(
  crossAxisCount: 2,
  // 0.51 leaves room for the "★ 4.5 (6)" row on a ~150 dp column.
  childAspectRatio: 0.51,
  crossAxisSpacing: VendoraTokens.gridGap,
  mainAxisSpacing: VendoraTokens.gridGap,
);

/// Bottom padding that keeps scroll content clear of the floating nav bar.
double floatingNavClearance(BuildContext context) =>
    context.tokens.floatingBarHeight + VendoraTokens.s24;

/// Quick add (qty 1). Guests get the login prompt; failures a mapped snackbar.
Future<void> addProductToCart(
  BuildContext context,
  WidgetRef ref,
  Product product,
) async {
  if (ref.read(authProvider) == null) {
    showLoginRequired(context);
    return;
  }
  final messenger = ScaffoldMessenger.of(context);
  try {
    await ref.read(cartProvider.notifier).addItem(product.id, 1);
    messenger.showSnackBar(
      SnackBar(
        content: Text('cart.added'.tr()),
        duration: const Duration(seconds: 1),
      ),
    );
  } catch (e) {
    final ex = AppException.from(e);
    final msg = ex is ValidationException && ex.message != null
        ? ex.message!
        : ex.messageKey.tr();
    messenger.showSnackBar(SnackBar(content: Text(msg)));
  }
}

/// Heart tap: flips the favourite right away (the provider rolls back on
/// failure; the error is shown here). Guests get the login prompt.
Future<void> toggleFavorite(
  BuildContext context,
  WidgetRef ref,
  int productId,
) async {
  if (ref.read(authProvider) == null) {
    showLoginRequired(context);
    return;
  }
  final messenger = ScaffoldMessenger.of(context);
  try {
    await ref.read(wishlistIdsProvider.notifier).toggle(productId);
  } catch (e) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(appExceptionText(e))));
  }
}

/// Item-index trigger for infinite scroll: independent of scroll events.
void scheduleLoadMore(
  WidgetRef ref,
  AsyncNotifierProvider<ProductListNotifier, ProductListState> provider,
  ProductListState s,
  int index,
) {
  if (!s.isLoadingMore &&
      s.hasMore &&
      s.loadMoreError == null &&
      index >= s.products.length - 6) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(provider.notifier).loadMore();
    });
  }
}

/// [Product] wired to the shared [ProductCard] (navigation + quick add).
class ProductTile extends ConsumerWidget {
  const ProductTile({
    super.key,
    required this.product,
    this.variant = ProductCardVariant.grid,
    this.heroScope,
  });

  final Product product;
  final ProductCardVariant variant;

  /// Makes the Hero tag unique per context (home rail / grid / list); the
  /// detail screen gets the tapped tag through the route `extra`.
  final String? heroScope;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tag = productHeroTag(product.id, scope: heroScope);
    final favorite = ref.watch(isFavoriteProvider(product.id));
    return ProductCard(
      variant: variant,
      name: product.name,
      storeName: product.storeName,
      price: product.unitPrice,
      image: product.primaryImage,
      fallbackAsset: CategoryImages.forName(product.categoryName),
      heroTag: tag,
      featuredLabel: variant == ProductCardVariant.featured
          ? 'home.featured'.tr()
          : null,
      onTap: () =>
          context.push('/individual/products/${product.id}', extra: tag),
      onAdd: product.stockQuantity > 0
          ? () => addProductToCart(context, ref, product)
          : null,
      addTooltip: 'common.addToCart'.tr(),
      isFavorite: favorite,
      onFavorite: () => toggleFavorite(context, ref, product.id),
      favoriteLabel: favorite ? 'wishlist.remove'.tr() : 'wishlist.add'.tr(),
      rating: product.averageRating,
      reviewCount: product.reviewCount,
    );
  }
}
