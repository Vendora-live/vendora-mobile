import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/features/shared/widgets/empty_state.dart';
import 'test_app.dart';

void main() {
  testWidgets('empty state is a layered circle composition, no images', (
    t,
  ) async {
    await t.pumpWidget(
      wrapApp(const EmptyState(icon: Icons.inbox, title: 'Nothing')),
    );
    final art = find.byKey(const Key('emptyState.illustration'));
    expect(art, findsOneWidget);
    final circles = find.descendant(
      of: art,
      matching: find.byWidgetPredicate(
        (w) =>
            w is DecoratedBox &&
            (w.decoration as BoxDecoration).shape == BoxShape.circle,
      ),
    );
    expect(circles.evaluate().length, greaterThanOrEqualTo(4));
    expect(
      find.descendant(of: art, matching: find.byIcon(Icons.inbox)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: art, matching: find.byType(Image)),
      findsNothing,
    );
    // Decoration is not announced; the title is.
    expect(find.text('Nothing'), findsOneWidget);
  });

  testWidgets('illustration fits a narrow, short viewport without overflow', (
    t,
  ) async {
    await t.pumpWidget(
      wrapApp(
        const SizedBox(
          width: 220,
          height: 260,
          child: EmptyState(
            icon: Icons.inbox,
            title: 'Nothing',
            message: 'Come back later',
          ),
        ),
      ),
    );
    expect(t.takeException(), isNull);
  });
}
