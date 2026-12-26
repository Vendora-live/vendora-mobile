import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_stripe/flutter_stripe.dart'
    show FailureCode, StripeException;
import 'package:go_router/go_router.dart';
import '../../../core/api/app_exception.dart';
import '../../../core/models/address.dart';
import '../../../core/models/order.dart';
import '../../../core/models/payment.dart';
import '../../../core/services/order_service.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../shared/providers/cart_provider.dart';
import '../orders/orders_controller.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/error_retry_view.dart';
import '../../shared/notifications/push_provider.dart';
import '../../shared/widgets/payment_success.dart';
import '../../shared/widgets/pressable.dart';
import '../../shared/widgets/price_text.dart';
import '../../shared/widgets/skeleton.dart';
import '../addresses/address_form_sheet.dart';
import '../addresses/addresses_controller.dart';
import '../cart/discounted_action_bar.dart';
import 'pay_order.dart';
import 'payment_method_picker.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  int? _selectedId;
  PaymentMethod _method = PaymentMethod.stripe;
  bool _isProcessing = false;
  String? _error;

  /// The explicitly chosen address, else the first one.
  Address? _selected(List<Address> list) {
    for (final a in list) {
      if (a.id == _selectedId) return a;
    }
    return list.isEmpty ? null : list.first;
  }

  Future<void> _addAddress() async {
    final created = await showAddressFormSheet(context);
    if (created != null && mounted) setState(() => _selectedId = created.id);
  }

  Future<void> _pay(int addressId) async {
    setState(() {
      _isProcessing = true;
      _error = null;
    });

    Order? order;
    try {
      final orderService = ref.read(orderServiceProvider);

      // 1 - Create order (the server empties the cart here)
      order = await orderService.createOrder(
        CreateOrderRequest(addressId: addressId),
      );
      ref.invalidate(ordersProvider); // the new order must show up in the list
      await ref.read(cartProvider.notifier).load();

      // 2 - Pay
      if (!mounted) return;
      final paid = await payOrder(context, ref, order.id, _method);
      if (!paid) {
        if (mounted) context.go('/individual/orders/${order.id}');
        return;
      }

      // 3 - Success: short animated confirmation, then on to the orders
      if (mounted) {
        await showPaymentSuccess(context);
        if (!mounted) return;
        await ref.read(pushProvider.notifier).askAfterOrder();
        if (!mounted) return;
        context.go('/individual/orders');
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('checkout.success'.tr())));
      }
    } catch (e) {
      if (!mounted) return;
      if (order == null) {
        // Order doesn't exist yet: stay here and show the error.
        setState(() => _error = AppException.from(e).messageKey.tr());
        return;
      }
      // Order exists (PENDING): continue on its detail page, where it can be paid.
      final cancelled =
          e is StripeException && e.error.code == FailureCode.Canceled;
      final message = e is StripeException
          ? (e.error.localizedMessage ?? 'checkout.paymentFailed'.tr())
          : appExceptionText(e);
      context.go('/individual/orders/${order.id}');
      if (!cancelled) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Widget _buildAddresses(
    AsyncValue<List<Address>> async,
    List<Address> list,
    Address? selected,
  ) {
    final t = context.tokens;
    if (async.hasError && list.isEmpty) {
      return ErrorRetryView(
        error: async.error!,
        onRetry: ref.read(addressesProvider.notifier).load,
      );
    }
    if (async.isLoading && list.isEmpty) {
      return Column(
        children: [
          for (var i = 0; i < 2; i++) ...[
            const Skeleton(shape: SkeletonShape.box, height: 64),
            const SizedBox(height: VendoraTokens.s8),
          ],
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (list.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: VendoraTokens.s12),
            child: Text(
              'checkout.noAddress'.tr(),
              style: Theme.of(
                context,
              ).textTheme.bodyMedium!.copyWith(color: t.muted),
            ),
          ),
        for (final a in list)
          Padding(
            padding: const EdgeInsets.only(bottom: VendoraTokens.s8),
            child: _AddressOption(
              address: a,
              selected: a.id == selected?.id,
              onTap: _isProcessing
                  ? null
                  : () => setState(() => _selectedId = a.id),
            ),
          ),
        AppButton(
          key: const Key('checkout-add-address'),
          variant: AppButtonVariant.secondary,
          expanded: true,
          icon: Icons.add_location_alt_outlined,
          label: 'checkout.addAddress'.tr(),
          onPressed: _isProcessing ? null : _addAddress,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final cart = ref.watch(cartProvider).valueOrNull;
    final addresses = ref.watch(addressesProvider);
    final list = addresses.valueOrNull ?? const <Address>[];
    final selected = _selected(list);
    final methods = ref.watch(paymentMethodsProvider).valueOrNull ?? const [];

    return Scaffold(
      appBar: AppBar(
        title: Text('checkout.title'.tr()),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'common.back'.tr(),
          onPressed: () => context.pop(),
        ),
      ),
      bottomNavigationBar: CartActionBar(
        key: const Key('checkout-pay'),
        label: 'cart.total'.tr(),
        price: cart?.effectiveTotal ?? 0,
        oldPrice: cart?.discountedTotal == null ? null : cart!.total,
        ctaLabel: 'checkout.payNow'.tr(),
        loading: _isProcessing,
        onCta: _isProcessing || selected == null
            ? null
            : () => _pay(selected.id),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(VendoraTokens.screenPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_error != null)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: VendoraTokens.s16),
                padding: const EdgeInsets.all(VendoraTokens.s12),
                decoration: BoxDecoration(
                  color: t.error.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(t.radiusCard),
                  border: Border.all(color: t.error.withValues(alpha: 0.25)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error_outline_rounded, color: t.error, size: 18),
                    const SizedBox(width: VendoraTokens.s10),
                    Expanded(
                      child: Text(
                        _error!,
                        style: tt.bodySmall!.copyWith(color: t.error),
                      ),
                    ),
                  ],
                ),
              ),

            // Order summary
            Text('checkout.orderSummary'.tr(), style: tt.titleMedium),
            const SizedBox(height: VendoraTokens.s12),
            if (cart != null)
              Container(
                padding: const EdgeInsets.all(VendoraTokens.s12),
                decoration: BoxDecoration(
                  color: t.card,
                  borderRadius: BorderRadius.circular(t.radiusCard),
                  boxShadow: t.cardShadow,
                ),
                child: Column(
                  children: [
                    for (final item in cart.items)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: VendoraTokens.s4,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${item.productName} x${item.quantity}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: tt.bodyMedium!.copyWith(color: t.fg),
                              ),
                            ),
                            PriceText(item.subtotal, size: PriceSize.small),
                          ],
                        ),
                      ),
                    if (cart.discountedTotal != null) ...[
                      const Divider(),
                      _SummaryRow(
                        label: 'cart.subtotal'.tr(),
                        value: PriceText(cart.total, size: PriceSize.small),
                      ),
                      const SizedBox(height: VendoraTokens.s4),
                      _SummaryRow(
                        key: const Key('checkout.discount'),
                        label: cart.appliedCouponCode?.isNotEmpty ?? false
                            ? 'coupon.discountLine'.tr(
                                args: [cart.appliedCouponCode!],
                              )
                            : 'cart.discount'.tr(),
                        value: PriceText(
                          -(cart.discountAmount ??
                              cart.total - cart.discountedTotal!),
                          size: PriceSize.small,
                          color: t.ok,
                        ),
                      ),
                      const SizedBox(height: VendoraTokens.s4),
                      _SummaryRow(
                        key: const Key('checkout.total'),
                        label: 'cart.total'.tr(),
                        value: PriceText(cart.effectiveTotal),
                      ),
                    ],
                  ],
                ),
              ),
            const SizedBox(height: VendoraTokens.s24),

            // Delivery address
            Text('checkout.deliveryAddress'.tr(), style: tt.titleMedium),
            const SizedBox(height: VendoraTokens.s12),
            _buildAddresses(addresses, list, selected),
            if (methods.length > 1) ...[
              const SizedBox(height: VendoraTokens.s24),
              PaymentMethodPicker(
                methods: methods,
                selected: _method,
                onPick: _isProcessing
                    ? null
                    : (m) => setState(() => _method = m),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AddressOption extends StatelessWidget {
  const _AddressOption({
    required this.address,
    required this.selected,
    required this.onTap,
  });

  final Address address;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return Semantics(
      selected: selected,
      button: true,
      child: Pressable(
        enabled: onTap != null,
        child: Material(
          color: selected ? t.soft : t.card,
          borderRadius: BorderRadius.circular(t.radiusCard),
          child: InkWell(
            key: Key('address-option-${address.id}'),
            borderRadius: BorderRadius.circular(t.radiusCard),
            onTap: onTap,
            child: Container(
              constraints: BoxConstraints(minHeight: t.minTouch),
              padding: const EdgeInsets.all(VendoraTokens.s12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(t.radiusCard),
                // Selected keeps a visible ring; others use the card shadow.
                border: selected
                    ? Border.all(color: t.primary, width: 2)
                    : null,
                boxShadow: selected ? null : t.cardShadow,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${address.district}, ${address.city}',
                          style: tt.titleSmall!.copyWith(color: t.fg),
                        ),
                        const SizedBox(height: VendoraTokens.s4),
                        Text(
                          address.fullAddress,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: tt.bodySmall!.copyWith(color: t.muted),
                        ),
                      ],
                    ),
                  ),
                  if (selected)
                    Icon(
                      Icons.check_circle,
                      key: Key('address-selected-${address.id}'),
                      color: t.primary,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({super.key, required this.label, required this.value});

  final String label;
  final Widget value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium!.copyWith(color: context.tokens.muted),
          ),
        ),
        value,
      ],
    );
  }
}
