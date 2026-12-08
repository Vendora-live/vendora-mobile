import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/core/theme/motion.dart';
import 'package:vendora_mobile/core/theme/vendora_tokens.dart';

void main() {
  test('motion tokens match the plan', () {
    expect(VendoraTokens.durPress, const Duration(milliseconds: 100));
    expect(VendoraTokens.durFast, const Duration(milliseconds: 150));
    expect(VendoraTokens.durBase, const Duration(milliseconds: 220));
    expect(VendoraTokens.durEnter, const Duration(milliseconds: 380));
    expect(VendoraTokens.stagger, const Duration(milliseconds: 60));
    expect(VendoraTokens.curveEnter, Curves.easeOutCubic);
    expect(VendoraTokens.curveExit, Curves.easeInCubic);
  });

  test('BackOutCurve starts at 0, ends at 1, overshoots in between', () {
    const c = BackOutCurve(1.4);
    expect(c.transform(0), 0);
    expect(c.transform(1), closeTo(1, 1e-9));
    final peak = [
      for (var i = 1; i < 20; i++) c.transform(i / 20),
    ].reduce((a, b) => a > b ? a : b);
    expect(peak, greaterThan(1));
    expect(peak, lessThan(1.15));
  });

  testWidgets('reduceMotion mirrors MediaQuery.disableAnimations', (t) async {
    late bool seen;
    Widget app(bool disable) => MediaQuery(
      data: MediaQueryData(disableAnimations: disable),
      child: Builder(
        builder: (context) {
          seen = reduceMotion(context);
          return const SizedBox();
        },
      ),
    );
    await t.pumpWidget(app(true));
    expect(seen, isTrue);
    await t.pumpWidget(app(false));
    expect(seen, isFalse);
  });
}
