import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:go_router/go_router.dart';
import '../../../core/models/order.dart';
import '../../../core/services/order_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../shared/providers/cart_provider.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _addressCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  bool _isProcessing = false;
  String? _error;

  @override
  void dispose() {
    _addressCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pay() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isProcessing = true;
      _error = null;
    });

    try {
      final orderService = ref.read(orderServiceProvider);

      // 1 — Create order
      final order = await orderService.createOrder(CreateOrderRequest(
        note: _noteCtrl.text.isNotEmpty ? _noteCtrl.text : null,
      ));

      // 2 — Create payment intent
      final clientSecret = await orderService.createPaymentIntent(order.id);

      // 3 — Init Stripe Payment Sheet
      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: clientSecret,
          merchantDisplayName: 'Vendora',
          style: ThemeMode.dark,
        ),
      );

      // 4 — Present Payment Sheet
      await Stripe.instance.presentPaymentSheet();

      // 5 — Success
      await ref.read(cartProvider.notifier).clear();
      if (mounted) {
        context.go('/individual/orders');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('checkout.success'.tr())),
        );
      }
    } on StripeException catch (e) {
      final msg = e.error.localizedMessage ?? '';
      if (!msg.toLowerCase().contains('cancel')) {
        setState(() => _error = msg.isNotEmpty ? msg : e.toString());
      }
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider).valueOrNull;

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
        child: Form(
          key: _formKey,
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
                    border: Border.all(color: AppColors.error.withValues(alpha: 0.25)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline_rounded,
                          color: AppColors.error, size: 18),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(_error!,
                            style: const TextStyle(
                                color: AppColors.error, fontSize: 13)),
                      ),
                    ],
                  ),
                ),

              // Order Summary
              Text('checkout.orderSummary'.tr(),
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              if (cart != null) ...[
                ...cart.items.map((item) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text('${item.productName} x${item.quantity}',
                                maxLines: 1, overflow: TextOverflow.ellipsis),
                          ),
                          Text('₺${item.subtotal.toStringAsFixed(2)}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w500)),
                        ],
                      ),
                    )),
                const Divider(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('cart.total'.tr(),
                        style: const TextStyle(fontWeight: FontWeight.w600)),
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
              Text('checkout.deliveryAddress'.tr(),
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              TextFormField(
                controller: _addressCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'checkout.addressHint'.tr(),
                ),
                validator: (v) => v == null || v.isEmpty
                    ? 'auth.required'.tr()
                    : null,
              ),
              const SizedBox(height: 20),

              // Note
              Text('checkout.note'.tr(),
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              TextField(
                controller: _noteCtrl,
                maxLines: 2,
                decoration:
                    InputDecoration(hintText: 'checkout.noteHint'.tr()),
              ),
              const SizedBox(height: 32),

              ElevatedButton(
                onPressed: _isProcessing ? null : _pay,
                child: _isProcessing
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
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
      ),
    );
  }
}
