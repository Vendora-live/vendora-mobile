import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/api/app_exception.dart';
import '../../../core/models/cart.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../shared/providers/cart_provider.dart';
import '../../shared/widgets/app_image.dart';
import '../../shared/widgets/bottom_action_bar.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/error_retry_view.dart';
import '../../shared/widgets/price_text.dart';
import '../../shared/widgets/quantity_stepper.dart';
import '../../shared/widgets/skeleton.dart';
import '../../shared/widgets/staggered_entrance.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(cartProvider);
    final cart = async.valueOrNull;
    final hasItems = cart != null && cart.items.isNotEmpty;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Header(
              count: hasItems ? cart.itemCount : null,
              onClear: hasItems ? () => _confirmClear(context, ref) : null,
            ),
            Expanded(
              child: async.when(
                skipLoadingOnReload: true,
                loading: () => const _CartSkeleton(),
                error: (e, _) => ErrorRetryView(
                  error: e,
                  onRetry: () => ref.read(cartProvider.notifier).load(),
                ),
                data: (cart) => cart == null || cart.items.isEmpty
                    ? EmptyState(
                        icon: Icons.shopping_bag_outlined,
                        title: 'cart.emptyTitle'.tr(),
                        message: 'cart.empty'.tr(),
                        actionLabel: 'cart.shopNow'.tr(),
                        onAction: () => context.go('/individual/home'),
                      )
                    : _CartList(cart: cart, reloading: async.isLoading),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: hasItems
          ? BottomActionBar(
              key: const Key('cart.checkout'),
              label: 'cart.total'.tr(),
              price: cart.effectiveTotal,
              ctaLabel: 'cart.pay'.tr(),
              onCta: () => context.push('/individual/checkout'),
            )
          : null,
    );
  }

  Future<void> _confirmClear(BuildContext context, WidgetRef ref) async {
    final t = context.tokens;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('cart.clearTitle'.tr()),
        content: Text('cart.clearConfirm'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('common.cancel'.tr()),
          ),
          TextButton(
            key: const Key('cart.clear.confirm'),
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: t.error),
            child: Text('cart.clear'.tr()),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(cartProvider.notifier).clear();
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('cart.cleared'.tr())));
      }
    } catch (e) {
      if (context.mounted) showCartError(context, e);
    }
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.count, required this.onClear});

  final int? count;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        VendoraTokens.screenPadding,
        VendoraTokens.s8,
        VendoraTokens.s8,
        VendoraTokens.s4,
      ),
      child: Row(
        children: [
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Flexible(
                  child: Text(
                    'cart.title'.tr(),
                    overflow: TextOverflow.ellipsis,
                    style: tt.headlineSmall,
                  ),
                ),
                if (count != null) ...[
                  const SizedBox(width: VendoraTokens.s8),
                  Text(
                    'cart.itemCount'.tr(args: ['$count']),
                    key: const Key('cart.count'),
                    style: tt.bodySmall!.copyWith(color: t.muted),
                  ),
                ],
              ],
            ),
          ),
          if (onClear != null)
            TextButton(
              key: const Key('cart.clear'),
              onPressed: onClear,
              style: TextButton.styleFrom(
                foregroundColor: t.error,
                minimumSize: Size(t.minTouch, t.minTouch),
              ),
              child: Text('cart.clear'.tr()),
            ),
        ],
      ),
    );
  }
}

class _CartSkeleton extends StatelessWidget {
  const _CartSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(VendoraTokens.screenPadding),
      itemCount: 4,
      separatorBuilder: (_, _) => const SizedBox(height: VendoraTokens.s10),
      itemBuilder: (_, _) => const Skeleton(shape: SkeletonShape.listTile),
    );
  }
}

class _CartList extends StatelessWidget {
  const _CartList({required this.cart, required this.reloading});

  final Cart cart;
  final bool reloading;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (reloading) const LinearProgressIndicator(minHeight: 2),
        Expanded(
          child: StaggerScope(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                VendoraTokens.screenPadding,
                VendoraTokens.s8,
                VendoraTokens.screenPadding,
                VendoraTokens.s16,
              ),
              itemCount: cart.items.length + 1,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: VendoraTokens.s10),
              itemBuilder: (_, i) => i < cart.items.length
                  ? staggerFirst(
                      index: i,
                      id: 'row-${cart.items[i].itemId}',
                      variant: StaggerVariant.list,
                      child: _CartItemRow(item: cart.items[i]),
                    )
                  : _CartSummary(cart: cart),
            ),
          ),
        ),
      ],
    );
  }
}

/// Behaviour kept from before: stepper changes the quantity (min 1) and a
/// swipe removes the item.
class _CartItemRow extends ConsumerWidget {
  const _CartItemRow({required this.item});
  final CartItem item;

  Future<void> _run(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    try {
      await action();
    } catch (e) {
      if (context.mounted) showCartError(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final notifier = ref.read(cartProvider.notifier);

    return Dismissible(
      key: Key('cart_${item.itemId}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: VendoraTokens.s20),
        decoration: BoxDecoration(
          color: t.error,
          borderRadius: BorderRadius.circular(t.radiusCard),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.delete_rounded, color: t.card),
            const SizedBox(height: VendoraTokens.s4),
            Text(
              'cart.delete'.tr(),
              style: tt.labelSmall!.copyWith(color: t.card),
            ),
          ],
        ),
      ),
      onDismissed: (_) => _run(context, () => notifier.removeItem(item.itemId)),
      child: Container(
        padding: const EdgeInsets.all(VendoraTokens.s8),
        decoration: BoxDecoration(
          color: t.card,
          borderRadius: BorderRadius.circular(t.radiusCard),
          boxShadow: t.cardShadow,
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(t.radiusImage),
              child: AppImage(
                source: item.image,
                width: t.cartThumb,
                height: t.cartThumb,
              ),
            ),
            const SizedBox(width: VendoraTokens.s10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.productName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: tt.bodyMedium!.copyWith(color: t.fg),
                  ),
                  const SizedBox(height: VendoraTokens.s4),
                  PriceText(item.unitPrice),
                ],
              ),
            ),
            const SizedBox(width: VendoraTokens.s4),
            QuantityStepper(
              value: item.quantity,
              incrementTooltip: 'cart.increase'.tr(),
              decrementTooltip: 'cart.decrease'.tr(),
              onChanged: (q) =>
                  _run(context, () => notifier.updateItem(item.itemId, q)),
            ),
          ],
        ),
      ),
    );
  }
}

class _CartSummary extends StatelessWidget {
  const _CartSummary({required this.cart});
  final Cart cart;

  Widget _row(BuildContext context, String label, Widget value, {Key? key}) {
    final tt = Theme.of(context).textTheme;
    return Row(
      key: key,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            style: tt.bodyMedium!.copyWith(color: context.tokens.muted),
          ),
        ),
        value,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final discounted = cart.discountedTotal;
    final coupon = cart.appliedCouponCode;
    return Container(
      padding: const EdgeInsets.all(VendoraTokens.s16),
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(t.radiusCard),
        boxShadow: t.cardShadow,
      ),
      child: Column(
        children: [
          _row(
            context,
            'cart.subtotal'.tr(),
            PriceText(cart.total, size: PriceSize.small),
          ),
          if (discounted != null) ...[
            const SizedBox(height: VendoraTokens.s8),
            _row(
              context,
              coupon == null || coupon.isEmpty
                  ? 'cart.discount'.tr()
                  : '${'cart.discount'.tr()} ($coupon)',
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('-', style: Theme.of(context).textTheme.bodySmall),
                  PriceText(
                    cart.total - discounted,
                    size: PriceSize.small,
                    color: t.ok,
                  ),
                ],
              ),
              key: const Key('cart.discount'),
            ),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: VendoraTokens.s12),
            child: Divider(),
          ),
          _row(context, 'cart.total'.tr(), PriceText(cart.effectiveTotal)),
        ],
      ),
    );
  }
}

/// Snackbar with a translated message; never the raw exception.
void showCartError(BuildContext context, Object error) {
  final e = AppException.from(error);
  final msg = e is ValidationException && e.message != null
      ? e.message!
      : e.messageKey.tr();
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
}
