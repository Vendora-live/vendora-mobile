import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/features/shared/widgets/price_text.dart';
import 'package:vendora_mobile/features/shared/widgets/quantity_stepper.dart';
import 'test_app.dart';

Widget _price(num v, {bool animate = true}) =>
    Center(child: PriceText(v, animate: animate));

Widget _stepper(int v, {bool animate = true, ValueChanged<int>? cb}) => Center(
  child: QuantityStepper(value: v, onChanged: cb ?? (_) {}, animate: animate),
);

void main() {
  group('PriceText.animate', () {
    testWidgets('off by default: no switcher', (t) async {
      await t.pumpWidget(wrapApp(_price(1, animate: false)));
      expect(find.byType(AnimatedSwitcher), findsNothing);
    });

    testWidgets('on: old and new overlap, then only new', (t) async {
      await t.pumpWidget(wrapApp(_price(1)));
      await t.pumpWidget(wrapApp(_price(2)));
      await t.pump(const Duration(milliseconds: 60));
      expect(find.text('₺1.00'), findsOneWidget);
      expect(find.text('₺2.00'), findsOneWidget);
      await t.pumpAndSettle();
      expect(find.text('₺1.00'), findsNothing);
      expect(find.text('₺2.00'), findsOneWidget);
    });

    testWidgets('reduced motion: final state immediately', (t) async {
      await t.pumpWidget(wrapApp(_price(1), disableAnimations: true));
      await t.pumpWidget(wrapApp(_price(2), disableAnimations: true));
      await t.pump();
      expect(find.text('₺1.00'), findsNothing);
      expect(find.text('₺2.00'), findsOneWidget);
    });
  });

  group('QuantityStepper animation', () {
    testWidgets('animated by default', (t) async {
      await t.pumpWidget(wrapApp(_stepper(1)));
      expect(find.byType(AnimatedSwitcher), findsOneWidget);
      await t.pumpWidget(wrapApp(_stepper(2)));
      await t.pump(const Duration(milliseconds: 60));
      expect(find.text('1'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      await t.pumpAndSettle();
      expect(find.text('1'), findsNothing);
    });

    testWidgets('animate:false has no switcher', (t) async {
      await t.pumpWidget(wrapApp(_stepper(1, animate: false)));
      expect(find.byType(AnimatedSwitcher), findsNothing);
    });

    testWidgets('reduced motion: final state immediately', (t) async {
      await t.pumpWidget(wrapApp(_stepper(1), disableAnimations: true));
      await t.pumpWidget(wrapApp(_stepper(2), disableAnimations: true));
      await t.pump();
      expect(find.text('1'), findsNothing);
      expect(find.text('2'), findsOneWidget);
    });
  });
}
