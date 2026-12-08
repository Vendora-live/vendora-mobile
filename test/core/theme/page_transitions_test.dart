import 'package:animations/animations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/core/router/fade_through_page.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/core/theme/motion.dart';

void main() {
  test('shared axis on Android; iOS keeps Cupertino swipe-back', () {
    for (final th in [AppTheme.light, AppTheme.dark]) {
      final b = th.pageTransitionsTheme.builders;
      expect(b[TargetPlatform.android], isA<VendoraSharedAxisBuilder>());
      expect(b[TargetPlatform.iOS], isA<CupertinoPageTransitionsBuilder>());
    }
  });

  testWidgets('shared-axis builder returns the child under reduced motion', (
    t,
  ) async {
    const child = SizedBox(key: Key('x'));
    late Widget out;
    await t.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: Builder(
          builder: (context) {
            out = const VendoraSharedAxisBuilder().buildTransitions<void>(
              PageRouteBuilder<void>(pageBuilder: (_, _, _) => child),
              context,
              kAlwaysCompleteAnimation,
              kAlwaysDismissedAnimation,
              child,
            );
            return out;
          },
        ),
      ),
    );
    expect(identical(out, child), isTrue);
  });

  testWidgets('fadeThroughPage: 200ms, fades through, reduced -> child', (
    t,
  ) async {
    const child = SizedBox(key: Key('x'));
    final page = fadeThroughPage<void>(key: const ValueKey('p'), child: child);
    expect(page.transitionDuration, const Duration(milliseconds: 200));
    Widget build(bool reduced) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: Builder(
          builder: (context) => page.transitionsBuilder(
            context,
            const AlwaysStoppedAnimation(0.5),
            kAlwaysDismissedAnimation,
            child,
          ),
        ),
      ),
    );
    await t.pumpWidget(build(false));
    expect(find.byType(FadeThroughTransition), findsOneWidget);
    await t.pumpWidget(build(true));
    expect(find.byType(FadeThroughTransition), findsNothing);
    expect(find.byKey(const Key('x')), findsOneWidget);
  });
}
