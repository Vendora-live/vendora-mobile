import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/core/models/order.dart';
import 'package:vendora_mobile/features/shared/widgets/quantity_stepper.dart';
import 'package:vendora_mobile/features/shared/widgets/status_badge.dart';
import 'package:vendora_mobile/features/shared/widgets/skeleton.dart';
import 'test_app.dart';

void main() {
  testWidgets('QuantityStepper +/- callbacks, 48dp targets, tooltips', (
    t,
  ) async {
    final calls = <String>[];
    await t.pumpWidget(
      wrapApp(
        Center(
          child: QuantityStepper(
            value: 2,
            onChanged: (v) => calls.add('$v'),
            incrementTooltip: 'More',
            decrementTooltip: 'Less',
          ),
        ),
      ),
    );
    expect(find.text('2'), findsOneWidget);
    await t.tap(find.byTooltip('More'));
    await t.tap(find.byTooltip('Less'));
    expect(calls, ['3', '1']);
    for (final k in ['quantity.minus', 'quantity.plus']) {
      final s = t.getSize(find.byKey(Key(k)));
      expect(s.width, greaterThanOrEqualTo(48));
      expect(s.height, greaterThanOrEqualTo(48));
    }
  });

  testWidgets('QuantityStepper minus disabled at min, plus at max', (t) async {
    final calls = <int>[];
    await t.pumpWidget(
      wrapApp(
        Center(child: QuantityStepper(value: 1, max: 1, onChanged: calls.add)),
      ),
    );
    await t.tap(find.byKey(const Key('quantity.minus')));
    await t.tap(find.byKey(const Key('quantity.plus')));
    expect(calls, isEmpty);
  });

  testWidgets('StatusBadge shows i18n key per status', (t) async {
    for (final s in OrderStatus.values) {
      await t.pumpWidget(wrapApp(StatusBadge(status: s)));
      expect(find.text('orders.status.${s.name}'), findsOneWidget);
    }
  });

  testWidgets('Skeleton shapes render; pulses unless animations disabled', (
    t,
  ) async {
    for (final shape in SkeletonShape.values) {
      await t.pumpWidget(
        wrapApp(
          SingleChildScrollView(
            child: SizedBox(width: 200, child: Skeleton(shape: shape)),
          ),
        ),
      );
      await t.pump(const Duration(milliseconds: 300));
    }
    await t.pumpWidget(wrapApp(const Skeleton(), disableAnimations: true));
    // no repeating ticker => settles
    await t.pumpAndSettle();
  });
}
