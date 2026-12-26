import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/vendora_tokens.dart';
import 'value_switcher.dart';

enum PriceSize { small, regular, large }

/// The only place money is formatted: `intl` currency, locale from the
/// active localization (easy_localization drives `Localizations`).
String formatPrice(BuildContext context, num amount) => NumberFormat.currency(
  locale: Localizations.maybeLocaleOf(context)?.toString() ?? 'en',
  symbol: '₺',
  decimalDigits: 2,
).format(amount);

class PriceText extends StatelessWidget {
  const PriceText(
    this.amount, {
    super.key,
    this.size = PriceSize.regular,
    this.color,
    this.animate = false,
  });

  final num amount;
  final PriceSize size;
  final Color? color;

  /// Slide + fade when [amount] changes (opt-in).
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final text = formatPrice(context, amount);
    final base = switch (size) {
      PriceSize.small => tt.bodySmall!,
      PriceSize.regular => tt.titleSmall!,
      PriceSize.large => tt.headlineMedium!,
    };
    final label = Text(
      text,
      style: base.copyWith(
        fontFamily: tt.bodyMedium!.fontFamily,
        fontWeight: FontWeight.w800,
        color: color ?? context.tokens.fg,
      ),
    );
    if (!animate) return label;
    return ValueSwitcher(
      valueKey: text,
      alignment: Alignment.centerLeft,
      child: label,
    );
  }
}
