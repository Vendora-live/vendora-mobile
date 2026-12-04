import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/core/theme/vendora_tokens.dart';
import 'package:vendora_mobile/features/shared/widgets/promo_banner.dart';
import 'package:vendora_mobile/features/shared/widgets/promo_carousel.dart';

import '../../../core/theme/contrast.dart';
import 'test_app.dart';

const _slides = [
  PromoSlide(
    title: 'T0',
    subtitle: 'S0',
    icon: Icons.local_offer_rounded,
    tone: PromoTone.primary,
  ),
  PromoSlide(
    title: 'T1',
    subtitle: 'S1',
    icon: Icons.storefront_rounded,
    tone: PromoTone.soft,
  ),
  PromoSlide(
    title: 'T2',
    subtitle: 'S2',
    icon: Icons.verified_user_rounded,
    tone: PromoTone.deep,
  ),
];

Widget _host({bool reduced = false, bool show = true}) => wrapApp(
  show
      ? const Padding(
          padding: EdgeInsets.all(16),
          child: PromoCarousel(slides: _slides),
        )
      : const SizedBox(),
  disableAnimations: reduced,
);

/// Index of the highlighted (wide) dot.
int _active(WidgetTester t) {
  for (var i = 0; i < _slides.length; i++) {
    final c = t.widget<AnimatedContainer>(find.byKey(Key('promo.dot.$i')));
    final w = (c.constraints ?? const BoxConstraints()).maxWidth;
    if (w > 10) return i;
  }
  return -1;
}

void main() {
  testWidgets('shows the first banner and one dot per slide', (t) async {
    await t.pumpWidget(_host());
    expect(find.text('T0'), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      expect(find.byKey(Key('promo.dot.$i')), findsOneWidget);
    }
    expect(_active(t), 0);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('auto-advances every 5 s and wraps to the first banner', (
    t,
  ) async {
    await t.pumpWidget(_host());
    await t.pump(const Duration(seconds: 4));
    expect(_active(t), 0);
    await t.pump(const Duration(seconds: 1, milliseconds: 100));
    await t.pumpAndSettle();
    expect(_active(t), 1);
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    expect(_active(t), 2);
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    expect(_active(t), 0);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a user drag pauses auto-advance and restarts the countdown', (
    t,
  ) async {
    await t.pumpWidget(_host());
    await t.pump(const Duration(seconds: 3));
    final g = await t.startGesture(t.getCenter(find.byType(PromoCarousel)));
    await g.moveBy(const Offset(-40, 0)); // past the touch slop: a drag
    await t.pump(const Duration(seconds: 8)); // finger still down
    expect(_active(t), 0);
    await g.moveBy(const Offset(-460, 0));
    await g.up();
    await t.pumpAndSettle(); // settles on page 1 (user-driven)
    expect(_active(t), 1);
    await t.pump(const Duration(seconds: 4)); // < 5 s since release
    expect(_active(t), 1);
    await t.pump(const Duration(seconds: 1, milliseconds: 200));
    await t.pumpAndSettle();
    expect(_active(t), 2); // resumed after release
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('reduced motion: no auto-advance, no timers', (t) async {
    await t.pumpWidget(_host(reduced: true));
    await t.pump(const Duration(seconds: 30));
    expect(_active(t), 0);
    expect(find.text('T0'), findsOneWidget);
    // Manual swipe still works.
    await t.drag(find.byType(PageView), const Offset(-600, 0));
    await t.pumpAndSettle();
    expect(_active(t), 1);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('reduced motion turned on mid-flight stops the timer', (t) async {
    await t.pumpWidget(_host());
    await t.pump(const Duration(seconds: 2));
    await t.pumpWidget(_host(reduced: true));
    await t.pump(const Duration(seconds: 30));
    expect(_active(t), 0);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('disposing cancels the timer (test fails on pending timers)', (
    t,
  ) async {
    await t.pumpWidget(_host());
    await t.pump(const Duration(seconds: 1));
    await t.pumpWidget(_host(show: false));
    expect(find.byType(PromoCarousel), findsNothing);
  });

  group('contrast', () {
    for (final theme in [AppTheme.light, AppTheme.dark]) {
      final tk = theme.extension<VendoraTokens>()!;
      final pairs = {
        PromoTone.primary: (tk.primary, tk.onPrimary),
        PromoTone.soft: (tk.soft, tk.softFg),
        PromoTone.deep: (tk.softFg, tk.soft),
      };
      for (final e in pairs.entries) {
        test('${theme.brightness.name} ${e.key} text is >= 4.5:1', () {
          expect(
            contrastRatio(e.value.$1, e.value.$2),
            greaterThanOrEqualTo(4.5),
          );
        });
        test('${theme.brightness.name} ${e.key} colours match PromoBanner', () {
          expect(PromoBanner.colorsFor(tk, e.key), e.value);
        });
      }
    }
  });
}
