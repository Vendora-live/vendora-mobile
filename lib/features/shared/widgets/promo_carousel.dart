import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/theme/motion.dart';
import '../../../core/theme/vendora_tokens.dart';
import 'promo_banner.dart';

/// Static content of one carousel page.
@immutable
class PromoSlide {
  const PromoSlide({
    required this.title,
    required this.subtitle,
    required this.icon,
    this.tone = PromoTone.primary,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final PromoTone tone;
}

/// Snapping banner carousel with animated page dots. Advances every
/// [interval] (wrapping to the first page); the countdown is cancelled while
/// the user drags and restarts when the scroll ends. Reduced motion turns the
/// auto-advance off (manual swiping still works). The single timer is
/// cancelled in dispose.
class PromoCarousel extends StatefulWidget {
  const PromoCarousel({
    super.key,
    required this.slides,
    this.interval = const Duration(seconds: 5),
  });

  final List<PromoSlide> slides;
  final Duration interval;

  @override
  State<PromoCarousel> createState() => _PromoCarouselState();
}

class _PromoCarouselState extends State<PromoCarousel> {
  final _controller = PageController();
  Timer? _timer;
  int _page = 0;
  bool _reduced = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = reduceMotion(context);
    if (reduced == _reduced && _timer != null) return;
    _reduced = reduced;
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    _timer = null;
    if (_reduced || widget.slides.length < 2) return;
    _timer = Timer(widget.interval, _advance);
  }

  void _advance() {
    if (!mounted || !_controller.hasClients) return;
    final next = (_page + 1) % widget.slides.length;
    // Rescheduled by the ScrollEnd notification of this animation.
    _controller.animateToPage(
      next,
      duration: VendoraTokens.durEnter,
      curve: VendoraTokens.curveEnter,
    );
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0) return false;
    if (n is ScrollStartNotification && n.dragDetails != null) {
      _timer?.cancel();
      _timer = null;
    } else if (n is ScrollEndNotification) {
      _schedule();
    }
    return false;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final dur = _reduced ? Duration.zero : VendoraTokens.durBase;
    return Column(
      key: const Key('promoCarousel'),
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: t.promoHeight,
          child: NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: PageView.builder(
              controller: _controller,
              itemCount: widget.slides.length,
              onPageChanged: (i) => setState(() => _page = i),
              itemBuilder: (_, i) {
                final s = widget.slides[i];
                // Small gap so neighbouring banners never touch while swiping.
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: VendoraTokens.s4,
                  ),
                  child: PromoBanner(
                    title: s.title,
                    subtitle: s.subtitle,
                    icon: s.icon,
                    tone: s.tone,
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: VendoraTokens.s8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < widget.slides.length; i++)
              AnimatedContainer(
                key: Key('promo.dot.$i'),
                duration: dur,
                curve: VendoraTokens.curveEnter,
                margin: const EdgeInsets.symmetric(
                  horizontal: VendoraTokens.s4 / 2,
                ),
                width: i == _page ? 20 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: i == _page ? t.primary : t.muted,
                  borderRadius: BorderRadius.circular(t.radiusPill),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
