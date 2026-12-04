import 'package:flutter/material.dart';
import '../../../core/theme/vendora_tokens.dart';
import 'app_button.dart';
import 'price_text.dart';

/// Floating buy/checkout bar: label + price on the left, CTA on the right.
class BottomActionBar extends StatelessWidget {
  const BottomActionBar({
    super.key,
    required this.label,
    required this.price,
    required this.ctaLabel,
    required this.onCta,
    this.loading = false,
  });

  final String label;
  final num price;
  final String ctaLabel;
  final VoidCallback? onCta;
  final bool loading;

  @override
  Widget build(BuildContext context) {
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
                    Text(label, style: Theme.of(context).textTheme.labelSmall),
                    PriceText(price, size: PriceSize.large, animate: true),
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
