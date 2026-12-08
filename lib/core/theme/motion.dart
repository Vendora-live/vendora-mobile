import 'package:animations/animations.dart';
import 'package:flutter/material.dart';

/// True when the OS asks for no animations. Every animated widget renders its
/// final state (zero duration) when this is set.
bool reduceMotion(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context);

/// "Back-out" easing (overshoots 1 then settles). `Curves.easeOutBack` is
/// fixed at 1.70158; the plan asks for 1.4, so it is built here. Only for the
/// stagger pop on grids and tiles.
class BackOutCurve extends Curve {
  const BackOutCurve([this.overshoot = 1.4]);
  final double overshoot;

  @override
  double transformInternal(double t) {
    final u = t - 1;
    return u * u * ((overshoot + 1) * u + overshoot) + 1;
  }
}

/// Horizontal shared-axis push/pop; no animation under reduced motion.
class VendoraSharedAxisBuilder extends PageTransitionsBuilder {
  const VendoraSharedAxisBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (reduceMotion(context)) return child;
    return SharedAxisTransition(
      animation: animation,
      secondaryAnimation: secondaryAnimation,
      transitionType: SharedAxisTransitionType.horizontal,
      child: child,
    );
  }
}
