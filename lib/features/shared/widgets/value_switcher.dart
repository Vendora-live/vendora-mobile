import 'package:flutter/widgets.dart';
import '../../../core/theme/motion.dart';
import '../../../core/theme/vendora_tokens.dart';

/// Swaps [child] with a slide + fade whenever [valueKey] changes (numbers,
/// prices). Renders [child] directly under reduced motion.
class ValueSwitcher extends StatelessWidget {
  const ValueSwitcher({
    super.key,
    required this.valueKey,
    required this.child,
    this.alignment = Alignment.center,
  });

  final Object valueKey;
  final Widget child;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    if (reduceMotion(context)) return child;
    return AnimatedSwitcher(
      duration: VendoraTokens.durBase,
      switchInCurve: VendoraTokens.curveEnter,
      switchOutCurve: VendoraTokens.curveExit,
      layoutBuilder: (current, previous) =>
          Stack(alignment: alignment, children: [...previous, ?current]),
      transitionBuilder: (c, anim) => FadeTransition(
        opacity: anim,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, 0.4),
            end: Offset.zero,
          ).animate(anim),
          child: c,
        ),
      ),
      child: KeyedSubtree(key: ValueKey(valueKey), child: child),
    );
  }
}
