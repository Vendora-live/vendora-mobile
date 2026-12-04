import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/features/shared/widgets/staggered_entrance.dart';
import 'test_app.dart';

double _opacityOf(WidgetTester t, Key itemKey) => t
    .widget<Opacity>(
      find.descendant(
        of: find.ancestor(
          of: find.byKey(itemKey),
          matching: find.byType(StaggeredEntrance),
        ),
        matching: find.byType(Opacity),
      ),
    )
    .opacity;

Widget _list({bool scoped = true, int items = 20}) {
  final list = ListView.builder(
    cacheExtent: 0,
    itemCount: items,
    itemBuilder: (_, i) => SizedBox(
      height: 200,
      child: StaggeredEntrance(
        index: i,
        id: scoped ? 'item-$i' : null,
        child: SizedBox(key: Key('item-$i'), height: 200),
      ),
    ),
  );
  return SizedBox(
    height: 400,
    child: scoped ? StaggerScope(child: list) : list,
  );
}

void main() {
  testWidgets(
    'scoped item plays once; scrolling away and back keeps it shown',
    (t) async {
      await t.pumpWidget(wrapApp(_list()));
      expect(_opacityOf(t, const Key('item-0')), 0); // starts hidden
      await t.pumpAndSettle();
      expect(_opacityOf(t, const Key('item-0')), 1);

      await t.drag(find.byType(ListView), const Offset(0, -3000));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('item-0')), findsNothing); // disposed
      await t.drag(find.byType(ListView), const Offset(0, 6000));
      await t.pump(); // one frame after it is rebuilt
      expect(find.byKey(const Key('item-0')), findsOneWidget);
      expect(_opacityOf(t, const Key('item-0')), 1);
    },
  );

  testWidgets('an item first built later (new id) still plays', (t) async {
    await t.pumpWidget(wrapApp(_list()));
    await t.pumpAndSettle();
    await t.drag(find.byType(ListView), const Offset(0, -1000));
    await t.pump();
    expect(_opacityOf(t, const Key('item-6')), lessThan(1));
    await t.pumpAndSettle();
    expect(_opacityOf(t, const Key('item-6')), 1);
  });

  testWidgets('without a scope every mount replays (unchanged behaviour)', (
    t,
  ) async {
    await t.pumpWidget(wrapApp(_list(scoped: false)));
    await t.pumpAndSettle();
    await t.drag(find.byType(ListView), const Offset(0, -3000));
    await t.pumpAndSettle();
    await t.drag(find.byType(ListView), const Offset(0, 6000));
    await t.pump();
    expect(_opacityOf(t, const Key('item-0')), 0);
    await t.pumpAndSettle();
  });

  testWidgets('reduced motion renders the final state at once', (t) async {
    await t.pumpWidget(wrapApp(_list(), disableAnimations: true));
    expect(_opacityOf(t, const Key('item-0')), 1);
  });

  testWidgets('staggerFirst animates the first 8 only', (t) async {
    await t.pumpWidget(
      wrapApp(
        Column(
          children: [
            for (final i in [0, 7, 8, 30])
              staggerFirst(
                index: i,
                id: 'x$i',
                child: SizedBox(key: Key('k$i'), height: 10),
              ),
          ],
        ),
      ),
    );
    for (final i in [0, 7]) {
      expect(
        find.ancestor(
          of: find.byKey(Key('k$i')),
          matching: find.byType(StaggeredEntrance),
        ),
        findsOneWidget,
      );
    }
    for (final i in [8, 30]) {
      expect(
        find.ancestor(
          of: find.byKey(Key('k$i')),
          matching: find.byType(StaggeredEntrance),
        ),
        findsNothing,
      );
    }
    await t.pumpAndSettle();
  });
}
