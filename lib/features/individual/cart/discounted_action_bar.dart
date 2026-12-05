import 'package:flutter/material.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/bottom_action_bar.dart';
import '../../shared/widgets/price_text.dart';

/// Cart / checkout bottom bar. Without a discount it is the shared
/// [BottomActionBar]; with one, the old total is shown struck through above
/// the discounted [price] (the shared bar only takes a text label).
class CartActionBar extends StatelessWidget {
  const CartActionBar({
    super.key,
    required this.label,
    required this.price,
    required this.ctaLabel,
    required this.onCta,
    this.oldPrice,
    this.loading = false,
  });

  final String label;
  final num price;

  /// Total before the coupon; null when there is no discount.
  final num? oldPrice;
  final String ctaLabel;
  final VoidCallback? onCta;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    if (oldPrice == null) {
      return BottomActionBar(
        label: label,
        price: price,
        ctaLabel: ctaLabel,
        onCta: onCta,
        loading: loading,
      );
    }
    final t = context.tokens;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          VendoraTokens.s12,
          0,
          VendoraTokens.s12,
          VendoraTokens.s12,
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(
            VendoraTokens.s16,
            VendoraTokens.s8,
            VendoraTokens.s8,
            VendoraTokens.s8,
          ),
          decoration: BoxDecoration(
            color: t.card,
            borderRadius: BorderRadius.circular(t.radiusFloatingBar),
            boxShadow: t.floatingShadow,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DefaultTextStyle.merge(
                      key: const Key('cart.total.old'),
                      style: const TextStyle(
                        decoration: TextDecoration.lineThrough,
                      ),
                      child: PriceText(
                        oldPrice!,
                        size: PriceSize.small,
                        color: t.muted,
                      ),
                    ),
                    Semantics(
                      label: label,
                      child: PriceText(
                        price,
                        size: PriceSize.large,
                        animate: true,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: t.ctaHeight,
                child: AppButton(
                  label: ctaLabel,
                  onPressed: onCta,
                  loading: loading,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
