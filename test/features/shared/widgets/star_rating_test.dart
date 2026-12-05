import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/core/theme/vendora_tokens.dart';
import 'package:vendora_mobile/features/shared/widgets/star_rating.dart';
import 'test_app.dart';

List<IconData> _icons(WidgetTester t, Finder scope) => t
    .widgetList<Icon>(find.descendant(of: scope, matching: find.byType(Icon)))
    .map((i) => i.icon!)
    .toList();

void main() {
  group('StarRating (display)', () {
    testWidgets('4.5 → 4 full, 1 half; filled stars use the rating token', (
      t,
    ) async {
      await t.pumpWidget(wrapApp(const StarRating(value: 4.5)));
      final scope = find.byType(StarRating);
      expect(_icons(t, scope), [
        Icons.star_rounded,
        Icons.star_rounded,
        Icons.star_rounded,
        Icons.star_rounded,
        Icons.star_half_rounded,
      ]);
      final first = t.widget<Icon>(
        find.descendant(of: scope, matching: find.byType(Icon)).first,
      );
      expect(first.color, VendoraTokens.light.rating);
    });

    testWidgets('3.2 rounds down to 3 full + 2 empty; 3.7 → half', (t) async {
      await t.pumpWidget(
        wrapApp(
          const Column(
            children: [
              StarRating(key: Key('a'), value: 3.2),
              StarRating(key: Key('b'), value: 3.7),
            ],
          ),
        ),
      );
      expect(_icons(t, find.byKey(const Key('a'))), [
        Icons.star_rounded,
        Icons.star_rounded,
        Icons.star_rounded,
        Icons.star_outline_rounded,
        Icons.star_outline_rounded,
      ]);
      expect(_icons(t, find.byKey(const Key('b')))[3], Icons.star_half_rounded);
    });

    testWidgets('compact shows one star + the number', (t) async {
      await t.pumpWidget(
        wrapApp(const StarRating.compact(value: 4.5, label: '4,5')),
      );
      final scope = find.byType(StarRating);
      expect(_icons(t, scope), [Icons.star_rounded]);
      expect(find.text('4,5'), findsOneWidget);
    });
  });

  group('StarRatingInput', () {
    testWidgets('tapping the n-th star selects n (fills 1…n from the left)', (
      t,
    ) async {
      final picked = <int>[];
      var value = 0;
      await t.pumpWidget(
        wrapApp(
          StatefulBuilder(
            builder: (context, setState) => StarRatingInput(
              value: value,
              onChanged: (v) => setState(() {
                value = v;
                picked.add(v);
              }),
            ),
          ),
        ),
      );
      await t.tap(find.byKey(const Key('starInput.4')));
      await t.pumpAndSettle();
      expect(picked, [4]);
      expect(_icons(t, find.byType(StarRatingInput)), [
        Icons.star_rounded,
        Icons.star_rounded,
        Icons.star_rounded,
        Icons.star_rounded,
        Icons.star_outline_rounded,
      ]);
      await t.tap(find.byKey(const Key('starInput.3')));
      await t.pumpAndSettle();
      expect(picked, [4, 3]);
      expect(
        _icons(
          t,
          find.byType(StarRatingInput),
        ).where((i) => i == Icons.star_rounded),
        hasLength(3),
      );
    });

    testWidgets('each star is a >= 48dp target with a semantic label', (
      t,
    ) async {
      final handle = t.ensureSemantics();
      await t.pumpWidget(
        wrapApp(Center(child: StarRatingInput(value: 2, onChanged: (_) {}))),
      );
      for (var i = 1; i <= 5; i++) {
        final s = t.getSize(find.byKey(Key('starInput.$i')));
        expect(s.width, greaterThanOrEqualTo(48));
        expect(s.height, greaterThanOrEqualTo(48));
      }
      // i18n key (translations are not loaded in tests).
      expect(find.bySemanticsLabel('reviews.starLabel'), findsNWidgets(5));
      handle.dispose();
    });

    testWidgets('disabled input ignores taps', (t) async {
      final picked = <int>[];
      await t.pumpWidget(
        wrapApp(
          StarRatingInput(value: 1, onChanged: picked.add, enabled: false),
        ),
      );
      await t.tap(find.byKey(const Key('starInput.5')));
      expect(picked, isEmpty);
    });
  });
}
