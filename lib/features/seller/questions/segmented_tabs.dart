import 'package:flutter/material.dart';
import '../../../core/theme/motion.dart';
import '../../../core/theme/vendora_tokens.dart';

/// Pill-shaped tab switcher whose accent indicator slides to the selected tab
/// (no slide when the user prefers reduced motion).
class SegmentedTabs extends StatelessWidget {
  const SegmentedTabs({
    super.key,
    required this.labels,
    required this.selected,
    required this.onChanged,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final n = labels.length;
    final x = n < 2 ? 0.0 : -1 + 2 * selected / (n - 1);
    final duration = reduceMotion(context)
        ? Duration.zero
        : VendoraTokens.durBase;
    return Container(
      height: t.minTouch + VendoraTokens.s8,
      margin: const EdgeInsets.symmetric(
        horizontal: VendoraTokens.screenPadding,
        vertical: VendoraTokens.s8,
      ),
      padding: const EdgeInsets.all(VendoraTokens.s4),
      decoration: BoxDecoration(
        color: t.soft,
        borderRadius: BorderRadius.circular(t.radiusPill),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            alignment: Alignment(x, 0),
            duration: duration,
            curve: VendoraTokens.curveEnter,
            child: FractionallySizedBox(
              widthFactor: 1 / n,
              heightFactor: 1,
              child: DecoratedBox(
                key: const Key('segmented.indicator'),
                decoration: BoxDecoration(
                  color: t.primary,
                  borderRadius: BorderRadius.circular(t.radiusPill),
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (var i = 0; i < n; i++)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == selected,
                    excludeSemantics: true,
                    label: labels[i],
                    child: InkWell(
                      borderRadius: BorderRadius.circular(t.radiusPill),
                      onTap: () => onChanged(i),
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: duration,
                          style: tt.labelLarge!.copyWith(
                            fontWeight: FontWeight.w800,
                            color: i == selected ? t.onPrimary : t.softFg,
                          ),
                          child: Text(
                            labels[i],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
