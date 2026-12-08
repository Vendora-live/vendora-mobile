import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/features/seller/questions/segmented_tabs.dart';

import '../../shared/widgets/test_app.dart';

void main() {
  testWidgets('indicator slides to the tapped tab', (t) async {
    var selected = 0;
    await t.pumpWidget(
      wrapApp(
        StatefulBuilder(
          builder: (context, setState) => SegmentedTabs(
            labels: const ['One', 'Two'],
            selected: selected,
            onChanged: (i) => setState(() => selected = i),
          ),
        ),
      ),
    );
    final indicator = find.byKey(const Key('segmented.indicator'));
    final start = t.getTopLeft(indicator).dx;
    await t.tap(find.text('Two'));
    await t.pump(); // starts the animation
    await t.pump(const Duration(milliseconds: 60));
    final mid = t.getTopLeft(indicator).dx;
    await t.pumpAndSettle();
    final end = t.getTopLeft(indicator).dx;
    expect(selected, 1);
    expect(mid, greaterThan(start));
    expect(mid, lessThan(end));
  });

  testWidgets('reduced motion jumps straight to the new tab', (t) async {
    var selected = 0;
    await t.pumpWidget(
      wrapApp(
        disableAnimations: true,
        StatefulBuilder(
          builder: (context, setState) => SegmentedTabs(
            labels: const ['One', 'Two'],
            selected: selected,
            onChanged: (i) => setState(() => selected = i),
          ),
        ),
      ),
    );
    final indicator = find.byKey(const Key('segmented.indicator'));
    final start = t.getTopLeft(indicator).dx;
    await t.tap(find.text('Two'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 1));
    final jumped = t.getTopLeft(indicator).dx;
    expect(jumped, greaterThan(start));
    await t.pumpAndSettle();
    expect(t.getTopLeft(indicator).dx, jumped);
  });
}
