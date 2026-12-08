import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/features/shared/widgets/staggered_entrance.dart';
import 'test_app.dart';

double _opacity(WidgetTester t) => t
    .widget<Opacity>(
      find.descendant(
        of: find.byType(StaggeredEntrance),
        matching: find.byType(Opacity),
      ),
    )
    .opacity;

Widget _host(int index, {StaggerVariant v = StaggerVariant.grid}) => Align(
  alignment: Alignment.topLeft,
  child: StaggeredEntrance(
    index: index,
    variant: v,
    child: const SizedBox(key: Key('c'), width: 100, height: 100),
  ),
);

void main() {
  for (final v in StaggerVariant.values) {
    testWidgets('$v: starts hidden/offset, ends at final state', (t) async {
      await t.pumpWidget(wrapApp(_host(0, v: v)));
      expect(_opacity(t), 0);
      final startTop = t.getTopLeft(find.byKey(const Key('c'))).dy;
      await t.pumpAndSettle();
      expect(_opacity(t), 1);
      final endTop = t.getTopLeft(find.byKey(const Key('c')));
      expect(t.getSize(find.byKey(const Key('c'))), const Size(100, 100));
      expect(startTop, greaterThan(endTop.dy));
    });
  }

  testWidgets('delay is index * 60ms', (t) async {
    await t.pumpWidget(wrapApp(_host(3)));
    await t.pump(const Duration(milliseconds: 150));
    expect(_opacity(t), 0); // still inside 180ms delay
    await t.pump(const Duration(milliseconds: 100));
    expect(_opacity(t), greaterThan(0));
    await t.pumpAndSettle();
    expect(_opacity(t), 1);
  });

  testWidgets('delay is capped after 8 items', (t) async {
    await t.pumpWidget(wrapApp(_host(50)));
    await t.pump(const Duration(milliseconds: 8 * 60 + 380 + 10));
    expect(_opacity(t), 1);
  });

  testWidgets('grid variant never exceeds opacity 1 (back curve)', (t) async {
    await t.pumpWidget(wrapApp(_host(0)));
    for (var i = 0; i < 20; i++) {
      await t.pump(const Duration(milliseconds: 20));
      expect(_opacity(t), inInclusiveRange(0, 1));
    }
    await t.pumpAndSettle();
  });

  testWidgets('reduced motion renders final state immediately', (t) async {
    await t.pumpWidget(wrapApp(_host(5), disableAnimations: true));
    expect(_opacity(t), 1);
    expect(t.getTopLeft(find.byKey(const Key('c'))).dy, 0 + _top(t));
    expect(t.hasRunningAnimations, isFalse);
  });

  testWidgets('plays once per mount and disposes cleanly mid-flight', (
    t,
  ) async {
    await t.pumpWidget(wrapApp(_host(0)));
    await t.pumpAndSettle();
    await t.pumpWidget(wrapApp(_host(0)));
    expect(_opacity(t), 1); // rebuild does not replay
    await t.pumpWidget(wrapApp(_host(0, v: StaggerVariant.list)));
    await t.pump(const Duration(milliseconds: 50));
    await t.pumpWidget(wrapApp(const SizedBox())); // dispose mid-flight
  });
}

double _top(WidgetTester t) => t.getTopLeft(find.byType(StaggeredEntrance)).dy;
