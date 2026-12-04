import 'dart:async';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/motion.dart';
import '../../../core/theme/vendora_tokens.dart';

/// How long the success state stays up before the flow continues.
const Duration paymentSuccessHold = Duration(milliseconds: 1200);

/// Full-screen success moment: a check pops into a soft circle, then the
/// title fades in. Reduced motion renders the final state at once.
class PaymentSuccessView extends StatefulWidget {
  const PaymentSuccessView({super.key});

  @override
  State<PaymentSuccessView> createState() => _PaymentSuccessViewState();
}

class _PaymentSuccessViewState extends State<PaymentSuccessView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (reduceMotion(context)) {
      _c.value = 1;
    } else {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Animation<double> _step(double from, double to, Curve curve) =>
      CurvedAnimation(
        parent: _c,
        curve: Interval(from, to, curve: curve),
      );

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final circle = _step(0, 0.6, VendoraTokens.curvePop);
    final check = _step(0.35, 1, VendoraTokens.curvePop);
    final title = _step(0.5, 1, VendoraTokens.curveEnter);
    return ColoredBox(
      key: const Key('paymentSuccess'),
      color: t.bg,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: SizedBox.square(
                dimension: 112,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    ScaleTransition(
                      scale: circle,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: t.soft,
                          shape: BoxShape.circle,
                        ),
                        child: const SizedBox.square(dimension: 112),
                      ),
                    ),
                    ScaleTransition(
                      scale: check,
                      child: Icon(
                        Icons.check_rounded,
                        size: 56,
                        color: t.softFg,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: VendoraTokens.s20),
            FadeTransition(
              opacity: title,
              child: Semantics(
                liveRegion: true,
                child: Text(
                  'checkout.successTitle'.tr(),
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge!.copyWith(color: t.fg),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shows [PaymentSuccessView] over the whole app for [paymentSuccessHold]
/// (same timing with reduced motion), then closes it. Completes when closed;
/// callers continue their navigation after the await.
Future<void> showPaymentSuccess(BuildContext context) =>
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: context.tokens.bg,
      transitionDuration: reduceMotion(context)
          ? Duration.zero
          : VendoraTokens.durFast,
      transitionBuilder: (_, a, _, child) =>
          FadeTransition(opacity: a, child: child),
      pageBuilder: (_, _, _) => const _SuccessRoute(),
    );

class _SuccessRoute extends StatefulWidget {
  const _SuccessRoute();

  @override
  State<_SuccessRoute> createState() => _SuccessRouteState();
}

class _SuccessRouteState extends State<_SuccessRoute> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(paymentSuccessHold, () {
      if (mounted) Navigator.of(context).pop();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // Not dismissible by back: the flow continues by itself.
  @override
  Widget build(BuildContext context) =>
      const PopScope(canPop: false, child: PaymentSuccessView());
}
