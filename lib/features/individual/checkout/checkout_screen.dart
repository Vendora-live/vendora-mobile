import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_stripe/flutter_stripe.dart'
    show FailureCode, StripeException;
import 'package:go_router/go_router.dart';
import '../../../core/api/app_exception.dart';
import '../../../core/models/address.dart';
import '../../../core/models/order.dart';
import '../../../core/services/order_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../shared/providers/cart_provider.dart';
import '../orders/orders_controller.dart';
import '../../shared/widgets/error_retry_view.dart';
import '../addresses/address_form_sheet.dart';
import '../addresses/addresses_controller.dart';
import 'stripe_payment.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  int? _selectedId;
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

      // 2 - Payment intent, 3 - PaymentSheet
      final clientSecret = await orderService.createPaymentIntent(order.id);
      await ref.read(stripePaymentProvider)(clientSecret);

      // 4 - Success
      if (mounted) {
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
          : AppException.from(e).messageKey.tr();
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
    if (async.hasError && list.isEmpty) {
      return ErrorRetryView(
        error: async.error!,
        onRetry: ref.read(addressesProvider.notifier).load,
      );
    }
    if (async.isLoading && list.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (list.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              'checkout.noAddress'.tr(),
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
        for (final a in list)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _AddressOption(
              address: a,
              selected: a.id == selected?.id,
              onTap: _isProcessing
                  ? null
                  : () => setState(() => _selectedId = a.id),
            ),
          ),
        OutlinedButton.icon(
          key: const Key('checkout-add-address'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
          ),
          onPressed: _isProcessing ? null : _addAddress,
          icon: const Icon(Icons.add_location_alt_outlined),
          label: Text('checkout.addAddress'.tr()),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider).valueOrNull;
    final addresses = ref.watch(addressesProvider);
    final list = addresses.valueOrNull ?? const <Address>[];
    final selected = _selected(list);

    return Scaffold(
      appBar: AppBar(
        title: Text('checkout.title'.tr()),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_error != null)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.error.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      color: AppColors.error,
                      size: 18,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _error!,
                        style: const TextStyle(
                          color: AppColors.error,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            // Order Summary
            Text(
              'checkout.orderSummary'.tr(),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            if (cart != null) ...[
              ...cart.items.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${item.productName} x${item.quantity}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        '₺${item.subtotal.toStringAsFixed(2)}',
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
              ),
              const Divider(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'cart.total'.tr(),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    '₺${cart.effectiveTotal.toStringAsFixed(2)}',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 28),

            // Delivery address
            Text(
              'checkout.deliveryAddress'.tr(),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            _buildAddresses(addresses, list, selected),
            const SizedBox(height: 32),

            ElevatedButton(
              key: const Key('checkout-pay'),
              onPressed: _isProcessing || selected == null
                  ? null
                  : () => _pay(selected.id),
              child: _isProcessing
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.lock_outline, size: 18),
                        const SizedBox(width: 8),
                        Text('checkout.payNow'.tr()),
                      ],
                    ),
            ),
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
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        key: Key('address-option-${address.id}'),
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected
                  ? AppColors.primary
                  : Theme.of(context).dividerColor,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${address.district}, ${address.city}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      address.fullAddress,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (selected)
                Icon(
                  Icons.check_circle,
                  key: Key('address-selected-${address.id}'),
                  color: AppColors.primary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
