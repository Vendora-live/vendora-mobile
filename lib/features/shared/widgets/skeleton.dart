import 'package:flutter/material.dart';
import '../../../core/theme/vendora_tokens.dart';

enum SkeletonShape { box, line, productCard, railCard, listTile }

/// Shimmer-free pulsing placeholder. Static when animations are disabled.
class Skeleton extends StatefulWidget {
  const Skeleton({
    super.key,
    this.shape = SkeletonShape.box,
    this.width,
    this.height,
  });

  final SkeletonShape shape;
  final double? width;
  final double? height;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  bool _running = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final animate = !MediaQuery.disableAnimationsOf(context);
    if (animate && !_running) {
      _c.repeat(reverse: true);
    } else if (!animate && _running) {
      _c.stop();
    }
    _running = animate;
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _block(VendoraTokens t, {double? w, double? h, double? r}) =>
      Container(
        width: w,
        height: h,
        decoration: BoxDecoration(
          color: t.soft,
          borderRadius: BorderRadius.circular(r ?? t.radiusChip),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final child = switch (widget.shape) {
      SkeletonShape.box => _block(
        t,
        w: widget.width,
        h: widget.height ?? t.minTouch,
        r: t.radiusImage,
      ),
      SkeletonShape.line => _block(t, w: widget.width, h: widget.height ?? 12),
      SkeletonShape.productCard => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          AspectRatio(
            aspectRatio: 1 / 1.075,
            child: _block(t, r: t.radiusImage),
          ),
          const SizedBox(height: VendoraTokens.s8),
          _block(t, w: 60, h: 10),
          const SizedBox(height: VendoraTokens.s6),
          _block(t, h: 12),
          const SizedBox(height: VendoraTokens.s4),
          _block(t, w: 90, h: 12),
          const SizedBox(height: VendoraTokens.s6),
          _block(t, w: 70, h: 14),
        ],
      ),
      SkeletonShape.railCard => SizedBox(
        width: t.railCardImage,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _block(t, w: t.railCardImage, h: t.railCardImage, r: t.radiusImage),
            const SizedBox(height: VendoraTokens.s6),
            _block(t, h: 12),
            const SizedBox(height: VendoraTokens.s4),
            _block(t, w: 60, h: 12),
          ],
        ),
      ),
      SkeletonShape.listTile => Row(
        children: [
          _block(t, w: t.cartThumb, h: t.cartThumb, r: t.radiusImage),
          const SizedBox(width: VendoraTokens.s10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _block(t, h: 12),
                const SizedBox(height: VendoraTokens.s6),
                _block(t, w: 80, h: 10),
                const SizedBox(height: VendoraTokens.s8),
                _block(t, w: 60, h: 14),
              ],
            ),
          ),
        ],
      ),
    };
    return ExcludeSemantics(
      child: FadeTransition(
        opacity: Tween<double>(begin: 0.55, end: 1).animate(_c),
        child: child,
      ),
    );
  }
}
