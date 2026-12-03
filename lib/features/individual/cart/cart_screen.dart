import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/models/cart.dart';
import '../../../core/theme/app_colors.dart';
import '../../shared/providers/cart_provider.dart';
import '../../shared/widgets/error_retry_view.dart';
import '../../../core/api/app_exception.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(cartProvider);
    final cart = async.valueOrNull;

    return Scaffold(
      appBar: AppBar(
        title: Text('cart.title'.tr()),
        actions: [
          if (cart != null && cart.items.isNotEmpty)
            TextButton(
              onPressed: () => _confirmClear(context, ref),
              child: Text('cart.clear'.tr(),
                  style:
                      const TextStyle(color: AppColors.error, fontSize: 13)),
            ),
        ],
      ),
      body: async.when(
        skipLoadingOnReload: true,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorRetryView(
          error: e,
          onRetry: () => ref.read(cartProvider.notifier).load(),
        ),
        data: (cart) => cart == null || cart.items.isEmpty
            ? _buildEmptyCart(context)
            : Column(
                children: [
                  if (async.isLoading)
                    const LinearProgressIndicator(minHeight: 2),
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                      itemCount: cart.items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, i) =>
                          _CartItemCard(item: cart.items[i]),
                    ),
                  ),
                  _CartSummary(cart: cart),
                ],
              ),
      ),
    );
  }

  Future<void> _confirmClear(BuildContext context, WidgetRef ref) async {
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
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('cart.clear'.tr(),
                style: const TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(cartProvider.notifier).clear();
    } catch (e) {
      if (context.mounted) showCartError(context, e);
    }
  }

  Widget _buildEmptyCart(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.shopping_bag_outlined,
                size: 44, color: AppColors.primary),
          ),
          const SizedBox(height: 20),
          Text(
            'cart.emptyTitle'.tr(),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            'cart.empty'.tr(),
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
          ),
          const SizedBox(height: 28),
          SizedBox(
            width: 180,
            child: ElevatedButton(
              onPressed: () => context.go('/individual/products'),
              child: Text('cart.shopNow'.tr()),
            ),
          ),
        ],
      ),
    );
  }
}

class _CartItemCard extends ConsumerWidget {
  final CartItem item;
  const _CartItemCard({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;

    return Dismissible(
      key: Key('cart_${item.itemId}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: AppColors.error,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.delete_rounded, color: Colors.white, size: 24),
            const SizedBox(height: 4),
            Text('cart.delete'.tr(),
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      ),
      onDismissed: (_) async {
        try {
          await ref.read(cartProvider.notifier).removeItem(item.itemId);
        } catch (e) {
          if (context.mounted) {
            showCartError(context, e);
          }
        }
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Product image
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: item.imageUrl != null
                  ? CachedNetworkImage(
                      imageUrl: item.imageUrl!,
                      width: 72,
                      height: 72,
                      fit: BoxFit.cover,
                      errorWidget: (_, _, _) => Container(
                        width: 72,
                        height: 72,
                        color: scheme.surfaceContainerHighest,
                        child: const Icon(Icons.image_not_supported_rounded,
                            color: AppColors.textMuted, size: 28),
                      ),
                    )
                  : Container(
                      width: 72,
                      height: 72,
                      color: scheme.surfaceContainerHighest,
                      child: const Icon(Icons.image_not_supported_rounded,
                          color: AppColors.textMuted, size: 28),
                    ),
            ),
            const SizedBox(width: 12),
            // Product info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.productName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w500, fontSize: 14, height: 1.3),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '₺${item.unitPrice.toStringAsFixed(2)}',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // Quantity controls
            _QuantityControl(item: item),
          ],
        ),
      ),
    );
  }
}

class _QuantityControl extends ConsumerWidget {
  final CartItem item;
  const _QuantityControl({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _SmallQtyBtn(
            icon: Icons.remove_rounded,
            onTap: item.quantity > 1
                ? () async {
                    try {
                      await ref
                          .read(cartProvider.notifier)
                          .updateItem(item.itemId, item.quantity - 1);
                    } catch (e) {
                      if (context.mounted) {
                        showCartError(context, e);
                      }
                    }
                  }
                : null,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text('${item.quantity}',
                style: const TextStyle(
                    fontWeight: FontWeight.w700, fontSize: 14)),
          ),
          _SmallQtyBtn(
            icon: Icons.add_rounded,
            onTap: () async {
              try {
                await ref
                    .read(cartProvider.notifier)
                    .updateItem(item.itemId, item.quantity + 1);
              } catch (e) {
                if (context.mounted) {
                  showCartError(context, e);
                }
              }
            },
          ),
        ],
      ),
    );
  }
}

class _SmallQtyBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  const _SmallQtyBtn({required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Icon(icon,
            size: 16,
            color:
                onTap != null ? AppColors.textPrimary : AppColors.textMuted),
      ),
    );
  }
}

class _CartSummary extends ConsumerWidget {
  final Cart cart;
  const _CartSummary({required this.cart});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: EdgeInsets.fromLTRB(
          20, 16, 20, MediaQuery.of(context).padding.bottom + 16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.07),
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
        ],
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag indicator
          Container(
            width: 36,
            height: 4,
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: Theme.of(context).dividerColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          if (cart.discountedTotal != null) ...[
            _SummaryRow(
              label: 'cart.subtotal'.tr(),
              value: '₺${cart.total.toStringAsFixed(2)}',
              strikethrough: true,
            ),
            const SizedBox(height: 6),
            _SummaryRow(
              label: 'cart.discount'.tr(),
              value:
                  '-₺${(cart.total - cart.discountedTotal!).toStringAsFixed(2)}',
              valueColor: AppColors.success,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Divider(
                  color: Theme.of(context).dividerColor, height: 1),
            ),
          ],
          _SummaryRow(
            label: 'cart.total'.tr(),
            value: '₺${cart.effectiveTotal.toStringAsFixed(2)}',
            isBold: true,
            valueColor: AppColors.primary,
            valueFontSize: 20,
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => context.push('/individual/checkout'),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.lock_outline_rounded, size: 16),
                const SizedBox(width: 8),
                Text('cart.checkout'.tr()),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool strikethrough;
  final bool isBold;
  final Color? valueColor;
  final double? valueFontSize;

  const _SummaryRow({
    required this.label,
    required this.value,
    this.strikethrough = false,
    this.isBold = false,
    this.valueColor,
    this.valueFontSize,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            color: isBold ? AppColors.textPrimary : AppColors.textSecondary,
            fontWeight: isBold ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: valueFontSize ?? 14,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
            color: valueColor,
            decoration: strikethrough ? TextDecoration.lineThrough : null,
            decorationColor: AppColors.textSecondary,
          ),
        ),
      ],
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
