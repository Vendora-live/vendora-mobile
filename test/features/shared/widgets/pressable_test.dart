import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/features/shared/widgets/pressable.dart';
import 'test_app.dart';

double _scale(WidgetTester t) =>
    t.widget<AnimatedScale>(find.byType(AnimatedScale)).scale;

void main() {
  Widget host({bool enabled = true, VoidCallback? onTap}) => Center(
    child: Pressable(
      enabled: enabled,
      child: InkWell(
        key: const Key('inner'),
        onTap: onTap ?? () {},
        child: const SizedBox(width: 100, height: 60),
      ),
    ),
  );

  testWidgets('scales to 0.97 on press, back on release, no layout shift', (
    t,
  ) async {
    await t.pumpWidget(wrapApp(host()));
    final before = t.getSize(find.byKey(const Key('inner')));
    expect(_scale(t), 1);
    final g = await t.startGesture(t.getCenter(find.byKey(const Key('inner'))));
    await t.pump(const Duration(milliseconds: 100));
    expect(_scale(t), 0.97);
    // Transform only: layout size is untouched while pressed.
    expect(t.getSize(find.byKey(const Key('inner'))), before);
    await g.up();
    await t.pumpAndSettle();
    expect(_scale(t), 1);
    expect(t.getSize(find.byKey(const Key('inner'))), before);
  });

  testWidgets('does not swallow taps', (t) async {
    var taps = 0;
    await t.pumpWidget(wrapApp(host(onTap: () => taps++)));
    await t.tap(find.byKey(const Key('inner')));
    await t.pumpAndSettle();
    expect(taps, 1);
  });

  testWidgets('disabled and reduced motion never scale', (t) async {
    await t.pumpWidget(wrapApp(host(enabled: false)));
    var g = await t.startGesture(t.getCenter(find.byKey(const Key('inner'))));
    await t.pump(const Duration(milliseconds: 100));
    expect(_scale(t), 1);
    await g.up();
    await t.pumpWidget(wrapApp(host(), disableAnimations: true));
    g = await t.startGesture(t.getCenter(find.byKey(const Key('inner'))));
    await t.pump();
    expect(_scale(t), 1);
    await g.up();
  });
}
