import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/features/shared/widgets/payment_success.dart';
import 'test_app.dart';

Widget _host({bool reduced = false, required void Function(bool) done}) =>
    wrapApp(
      Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            await showPaymentSuccess(context);
            done(true);
          },
          child: const Text('go'),
        ),
      ),
      disableAnimations: reduced,
    );

/// Painted width of the check (includes the scale transform).
double _checkWidth(WidgetTester t) {
  final f = find.byIcon(Icons.check_rounded);
  return t.getBottomRight(f).dx - t.getTopLeft(f).dx;
}

void main() {
  testWidgets('shows the success state for ~1.2 s, then closes', (t) async {
    var done = false;
    await t.pumpWidget(_host(done: (v) => done = v));
    await t.tap(find.text('go'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('paymentSuccess')), findsOneWidget);
    expect(find.text('checkout.successTitle'), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);

    await t.pump(const Duration(milliseconds: 900));
    expect(find.byKey(const Key('paymentSuccess')), findsOneWidget);
    expect(done, isFalse);

    await t.pump(const Duration(milliseconds: 300));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('paymentSuccess')), findsNothing);
    expect(done, isTrue);
  });

  testWidgets('animates in: check starts small, ends full size', (t) async {
    await t.pumpWidget(_host(done: (_) {}));
    await t.tap(find.text('go'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 60));
    final early = _checkWidth(t);
    await t.pump(const Duration(milliseconds: 600));
    final late = _checkWidth(t);
    expect(early, lessThan(late));
    await t.pumpAndSettle(const Duration(milliseconds: 100));
  });

  testWidgets('reduced motion: final state at once, same 1.2 s timing', (
    t,
  ) async {
    var done = false;
    await t.pumpWidget(_host(reduced: true, done: (v) => done = v));
    await t.tap(find.text('go'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 20));
    final size = _checkWidth(t);
    expect(size, greaterThan(40)); // already full size
    await t.pump(const Duration(milliseconds: 1000));
    expect(done, isFalse);
    await t.pump(const Duration(milliseconds: 300));
    await t.pumpAndSettle();
    expect(done, isTrue);
  });

  testWidgets('back button does not dismiss it early', (t) async {
    await t.pumpWidget(_host(done: (_) {}));
    await t.tap(find.text('go'));
    await t.pump(const Duration(milliseconds: 500));
    await t.binding.handlePopRoute();
    await t.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('paymentSuccess')), findsOneWidget);
    await t.pump(const Duration(seconds: 2));
    await t.pumpAndSettle();
  });
}
