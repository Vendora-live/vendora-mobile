import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/payment.dart';
import '../../../core/services/order_service.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../shared/widgets/pressable.dart';

/// What the buyer can pay with. Stripe always works, so it is the answer when
/// the list cannot be loaded.
final paymentMethodsProvider = FutureProvider.autoDispose<List<PaymentMethod>>((
  ref,
) async {
  try {
    return await ref.read(orderServiceProvider).getPaymentMethods();
  } catch (_) {
    return const [PaymentMethod.stripe];
  }
});

/// One card per payment method.
class PaymentMethodPicker extends StatelessWidget {
  const PaymentMethodPicker({
    super.key,
    required this.methods,
    required this.onPick,
    this.selected,
  });

  final List<PaymentMethod> methods;
  final PaymentMethod? selected;
  final ValueChanged<PaymentMethod>? onPick;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'payment.title'.tr(),
        style: Theme.of(context).textTheme.titleMedium,
      ),
      const SizedBox(height: VendoraTokens.s12),
      for (final method in methods)
        Padding(
          padding: const EdgeInsets.only(bottom: VendoraTokens.s8),
          child: _MethodCard(
            method: method,
            selected: method == selected,
            onTap: onPick == null ? null : () => onPick!(method),
          ),
        ),
    ],
  );
}

/// Asks for the method when there is a choice; null when dismissed.
Future<PaymentMethod?> choosePaymentMethod(
  BuildContext context,
  List<PaymentMethod> methods,
) async {
  if (methods.length < 2) return PaymentMethod.stripe;
  return showModalBottomSheet<PaymentMethod>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(VendoraTokens.screenPadding),
        child: PaymentMethodPicker(
          methods: methods,
          onPick: (method) => Navigator.of(context).pop(method),
        ),
      ),
    ),
  );
}

class _MethodCard extends StatelessWidget {
  const _MethodCard({
    required this.method,
    required this.selected,
    required this.onTap,
  });

  final PaymentMethod method;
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
            key: Key('payment-method-${method.name}'),
            borderRadius: BorderRadius.circular(t.radiusCard),
            onTap: onTap,
            child: Container(
              constraints: BoxConstraints(minHeight: t.minTouch),
              padding: const EdgeInsets.all(VendoraTokens.s12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(t.radiusCard),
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
                          'payment.${method.name}'.tr(),
                          style: tt.titleSmall!.copyWith(color: t.fg),
                        ),
                        const SizedBox(height: VendoraTokens.s4),
                        Text(
                          'payment.${method.name}Hint'.tr(),
                          style: tt.bodySmall!.copyWith(color: t.muted),
                        ),
                      ],
                    ),
                  ),
                  if (selected) Icon(Icons.check_circle, color: t.primary),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
