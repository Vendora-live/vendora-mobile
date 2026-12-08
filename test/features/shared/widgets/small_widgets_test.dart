import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/features/shared/widgets/category_tile.dart';
import 'package:vendora_mobile/features/shared/widgets/section_header.dart';
import 'package:vendora_mobile/features/shared/widgets/promo_banner.dart';
import 'package:vendora_mobile/features/shared/widgets/empty_state.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/core/theme/vendora_tokens.dart';
import 'test_app.dart';

void main() {
  testWidgets(
    'CategoryTile: label, tap, >=48 target (52dp circle), tile colour by index',
    (t) async {
      var taps = 0;
      await t.pumpWidget(
        wrapApp(
          CategoryTile(
            index: 7,
            icon: Icons.devices,
            label: 'Electronics',
            onTap: () => taps++,
          ),
        ),
      );
      expect(find.text('Electronics'), findsOneWidget);
      expect(
        t.getSize(find.byKey(const Key('categoryTile.box'))),
        const Size(52, 52),
      );
      final deco =
          t.widget<Ink>(find.byKey(const Key('categoryTile.box'))).decoration
              as BoxDecoration;
      expect(deco.color, VendoraTokens.light.tiles[1].bg); // 7 % 6
      await t.tap(find.text('Electronics'));
      expect(taps, 1);
      expect(t.getSize(find.byType(InkWell)).height, greaterThanOrEqualTo(48));
    },
  );

  testWidgets('SectionHeader: action shown only with onAction', (t) async {
    await t.pumpWidget(wrapApp(const SectionHeader(title: 'New')));
    expect(find.text('New'), findsOneWidget);
    expect(find.byType(TextButton), findsNothing);

    var taps = 0;
    await t.pumpWidget(
      wrapApp(
        SectionHeader(
          title: 'New',
          actionLabel: 'See all',
          onAction: () => taps++,
        ),
      ),
    );
    await t.tap(find.text('See all'));
    expect(taps, 1);
  });

  testWidgets('PromoBanner is 96 high with title and subtitle', (t) async {
    await t.pumpWidget(
      wrapApp(
        const PromoBanner(
          title: 'Free shipping',
          subtitle: 'Over 500',
          icon: Icons.local_shipping,
        ),
      ),
    );
    expect(find.text('Free shipping'), findsOneWidget);
    expect(find.text('Over 500'), findsOneWidget);
    expect(t.getSize(find.byKey(const Key('promoBanner'))).height, 96);
  });

  testWidgets('EmptyState: texts, optional action', (t) async {
    await t.pumpWidget(
      wrapApp(
        const EmptyState(
          icon: Icons.inbox,
          title: 'Nothing',
          message: 'Come back later',
        ),
      ),
    );
    expect(find.text('Nothing'), findsOneWidget);
    expect(find.text('Come back later'), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);

    var taps = 0;
    await t.pumpWidget(
      wrapApp(
        EmptyState(
          icon: Icons.inbox,
          title: 'Nothing',
          message: 'm',
          actionLabel: 'Shop',
          onAction: () => taps++,
        ),
      ),
    );
    await t.tap(find.text('Shop'));
    expect(taps, 1);
  });

  test('theme extension reachable', () {
    expect(AppTheme.light.extension<VendoraTokens>(), isNotNull);
  });

  testWidgets('CategoryTile is a 52dp circle', (t) async {
    await t.pumpWidget(
      wrapApp(const CategoryTile(index: 0, icon: Icons.home, label: 'Home')),
    );
    final box = find.byKey(const Key('categoryTile.box'));
    expect(t.getSize(box), const Size(52, 52));
    final deco = t.widget<Ink>(box).decoration! as BoxDecoration;
    expect(deco.shape, BoxShape.circle);
  });

  testWidgets('PromoBanner uses primary background', (t) async {
    await t.pumpWidget(
      wrapApp(const PromoBanner(title: 'x', icon: Icons.local_shipping)),
    );
    final m = t.widget<Material>(
      find
          .descendant(
            of: find.byType(PromoBanner),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(m.color, VendoraTokens.light.primary);
  });
}
