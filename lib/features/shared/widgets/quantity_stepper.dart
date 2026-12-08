import 'package:flutter/material.dart';
import '../../../core/theme/vendora_tokens.dart';
import 'value_switcher.dart';

class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 1,
    this.max,
    this.incrementTooltip,
    this.decrementTooltip,
    this.animate = true,
  });

  final int value;
  final ValueChanged<int> onChanged;
  final int min;
  final int? max;
  final String? incrementTooltip;
  final String? decrementTooltip;

  /// Slide + fade the value on change.
  final bool animate;

  Widget _btn(
    BuildContext context,
    Key key,
    IconData icon,
    String? tip,
    VoidCallback? onTap,
  ) {
    final t = context.tokens;
    return Tooltip(
      message: tip ?? '',
      child: InkWell(
        key: key,
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: t.minTouch,
          height: t.minTouch,
          child: Center(
            child: Icon(
              icon,
              size: 18,
              color: onTap == null ? t.muted : t.softFg,
            ),
          ),
        ),
      ),
    );
  }

  Widget _value(BuildContext context) {
    final text = Text(
      '$value',
      style: Theme.of(
        context,
      ).textTheme.labelLarge!.copyWith(color: context.tokens.softFg),
    );
    return animate ? ValueSwitcher(valueKey: value, child: text) : text;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final canDec = value > min;
    final canInc = max == null || value < max!;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: t.soft,
        borderRadius: BorderRadius.circular(t.radiusQty),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _btn(
            context,
            const Key('quantity.minus'),
            Icons.remove_rounded,
            decrementTooltip,
            canDec ? () => onChanged(value - 1) : null,
          ),
          Semantics(liveRegion: true, child: _value(context)),
          _btn(
            context,
            const Key('quantity.plus'),
            Icons.add_rounded,
            incrementTooltip,
            canInc ? () => onChanged(value + 1) : null,
          ),
        ],
      ),
    );
  }
}
