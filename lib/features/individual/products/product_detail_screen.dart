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
import '../../shared/widgets/app_image.dart';
import '../../shared/widgets/bottom_action_bar.dart';
import '../../shared/widgets/error_retry_view.dart';
import '../../shared/widgets/login_prompt.dart';
import '../../shared/widgets/price_text.dart';
import '../../shared/widgets/product_card.dart';
import '../../shared/widgets/quantity_stepper.dart';
import '../../shared/widgets/skeleton.dart';
import 'products_controller.dart';

class ProductDetailScreen extends ConsumerStatefulWidget {
  final int productId;

  /// Hero tag of the card that opened this screen (see [productHeroTag]).
  final String? heroTag;
  const ProductDetailScreen({super.key, required this.productId, this.heroTag});

  @override
  ConsumerState<ProductDetailScreen> createState() =>
      _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  String get _heroTag => widget.heroTag ?? productHeroTag(widget.productId);

  int _quantity = 1;
  int _imageIndex = 0;
  bool _addingToCart = false;

  Future<void> _addToCart(Product product) async {
    if (ref.read(authProvider) == null) {
      showLoginRequired(context);
      return;
    }
    setState(() => _addingToCart = true);
    try {
      await ref.read(cartProvider.notifier).addItem(product.id, _quantity);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('cart.added'.tr()),
            action: SnackBarAction(
              label: 'cart.view'.tr(),
              onPressed: () => context.go('/individual/cart'),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        final ex = AppException.from(e);
        final msg = ex is ValidationException && ex.message != null
            ? ex.message!
            : ex.messageKey.tr();
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(msg)));
      }
    } finally {
      if (mounted) setState(() => _addingToCart = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(productDetailProvider(widget.productId));

    return async.when(
      loading: () => Scaffold(
        body: Stack(
          children: [
            Column(
              children: [
                _GalleryFrame(
                  child: Hero(
                    tag: _heroTag,
                    child: Skeleton(height: context.tokens.galleryHeight),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.all(VendoraTokens.screenPadding),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Skeleton(shape: SkeletonShape.line, width: 120),
                      SizedBox(height: VendoraTokens.s12),
                      Skeleton(shape: SkeletonShape.line, height: 18),
                      SizedBox(height: VendoraTokens.s12),
                      Skeleton(
                        shape: SkeletonShape.line,
                        width: 90,
                        height: 22,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const _BackButton(),
          ],
        ),
      ),
      error: (e, _) => Scaffold(
        body: Stack(
          children: [
            ErrorRetryView(
              error: e,
              onRetry: () =>
                  ref.invalidate(productDetailProvider(widget.productId)),
            ),
            const _BackButton(),
          ],
        ),
      ),
      data: (product) => Scaffold(
        body: _buildBody(product),
        bottomNavigationBar: BottomActionBar(
          label: 'products.price'.tr(),
          price: product.unitPrice * _quantity,
          ctaLabel: 'products.addToCart'.tr(),
          loading: _addingToCart,
          onCta: product.stockQuantity > 0 && !_addingToCart
              ? () => _addToCart(product)
              : null,
        ),
      ),
    );
  }

  Widget _buildBody(Product p) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final inStock = p.stockQuantity > 0;
    final fallback = CategoryImages.forName(p.categoryName);

    return Stack(
      children: [
        SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _GalleryFrame(
                child: SizedBox(
                  height: t.galleryHeight,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: p.images.isEmpty
                            ? Hero(
                                tag: _heroTag,
                                child: AppImage(
                                  source: p.primaryImage,
                                  fallbackAsset: fallback,
                                ),
                              )
                            : PageView.builder(
                                itemCount: p.images.length,
                                onPageChanged: (i) =>
                                    setState(() => _imageIndex = i),
                                itemBuilder: (_, i) {
                                  final img = AppImage(
                                    source: p.images[i].image,
                                    fallbackAsset: fallback,
                                  );
                                  // Only the first image is the Hero target.
                                  return i == 0
                                      ? Hero(tag: _heroTag, child: img)
                                      : img;
                                },
                              ),
                      ),
                      if (p.images.length > 1)
                        Positioned(
                          bottom: VendoraTokens.s12,
                          left: 0,
                          right: 0,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(
                              p.images.length,
                              (i) => AnimatedContainer(
                                key: Key('detail.dot.$i'),
                                duration: const Duration(milliseconds: 200),
                                margin: const EdgeInsets.symmetric(
                                  horizontal: VendoraTokens.s4 / 2,
                                ),
                                width: i == _imageIndex ? 20 : 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: i == _imageIndex ? t.primary : t.muted,
                                  borderRadius: BorderRadius.circular(
                                    t.radiusPill,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  VendoraTokens.screenPadding,
                  VendoraTokens.s16,
                  VendoraTokens.screenPadding,
                  0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (p.storeName != null && p.storeName!.isNotEmpty) ...[
                      Container(
                        key: const Key('detail.store'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: VendoraTokens.s10,
                          vertical: VendoraTokens.s4,
                        ),
                        decoration: BoxDecoration(
                          color: t.soft,
                          borderRadius: BorderRadius.circular(t.radiusPill),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.storefront_rounded,
                              size: 16,
                              color: t.softFg,
                            ),
                            const SizedBox(width: VendoraTokens.s6),
                            Flexible(
                              child: Text(
                                p.storeName!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: tt.labelMedium!.copyWith(
                                  color: t.softFg,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: VendoraTokens.s12),
                    ],
                    Text(p.name, style: tt.titleLarge),
                    const SizedBox(height: VendoraTokens.s8),
                    PriceText(p.unitPrice, size: PriceSize.large),
                    const SizedBox(height: VendoraTokens.s8),
                    Row(
                      children: [
                        Icon(
                          inStock
                              ? Icons.check_circle_rounded
                              : Icons.cancel_rounded,
                          size: 16,
                          color: inStock ? t.ok : t.error,
                        ),
                        const SizedBox(width: VendoraTokens.s6),
                        Text(
                          inStock
                              ? 'products.inStock'.tr(
                                  args: ['${p.stockQuantity}'],
                                )
                              : 'products.outOfStock'.tr(),
                          style: tt.labelLarge!.copyWith(
                            color: inStock ? t.ok : t.error,
                          ),
                        ),
                      ],
                    ),
                    if (inStock) ...[
                      const SizedBox(height: VendoraTokens.s12),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'products.quantity'.tr(),
                              style: tt.bodyMedium,
                            ),
                          ),
                          QuantityStepper(
                            value: _quantity,
                            max: p.stockQuantity,
                            onChanged: (v) => setState(() => _quantity = v),
                            incrementTooltip: 'cart.increase'.tr(),
                            decrementTooltip: 'cart.decrease'.tr(),
                          ),
                        ],
                      ),
                    ],
                    if (p.description != null && p.description!.isNotEmpty) ...[
                      const SizedBox(height: VendoraTokens.s20),
                      Text('products.description'.tr(), style: tt.titleMedium),
                      const SizedBox(height: VendoraTokens.s8),
                      Text(
                        p.description!,
                        style: tt.bodyMedium!.copyWith(
                          color: t.muted,
                          height: 1.6,
                        ),
                      ),
                    ],
                    SizedBox(height: t.floatingBarHeight + VendoraTokens.s32),
                  ],
                ),
              ),
            ],
          ),
        ),
        const _BackButton(),
      ],
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Positioned(
      top:
          MediaQuery.paddingOf(context).top +
          VendoraTokens.s6 +
          VendoraTokens.s12,
      left: VendoraTokens.s12 + VendoraTokens.s12,
      child: Material(
        color: t.card,
        shape: const CircleBorder(),
        elevation: 0,
        child: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: t.fg),
          tooltip: 'common.back'.tr(),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/individual/home'),
        ),
      ),
    );
  }
}

/// Rounded gallery inset 12dp from the sides, below the status bar.
class _GalleryFrame extends StatelessWidget {
  const _GalleryFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      VendoraTokens.s12,
      MediaQuery.paddingOf(context).top + VendoraTokens.s6,
      VendoraTokens.s12,
      0,
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(context.tokens.radiusGallery),
      child: child,
    ),
  );
}
