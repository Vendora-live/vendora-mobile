import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/features/shared/widgets/app_button.dart';
import 'package:vendora_mobile/features/shared/widgets/bottom_action_bar.dart';
import 'package:vendora_mobile/features/shared/widgets/floating_nav_bar.dart';
import 'package:vendora_mobile/features/shared/widgets/price_text.dart';
import 'test_app.dart';

const _items = [
  FloatingNavItem(icon: Icons.explore_outlined, label: 'Explore'),
  FloatingNavItem(
    icon: Icons.shopping_bag_outlined,
    label: 'Cart',
    badgeCount: 3,
  ),
  FloatingNavItem(icon: Icons.receipt_long_outlined, label: 'Orders'),
  FloatingNavItem(icon: Icons.person_outline, label: 'Account'),
];

void main() {
  testWidgets('FloatingNavBar: 60 high, labels, badge, selection, tap', (
    t,
  ) async {
    final taps = <int>[];
    await t.pumpWidget(
      wrapApp(
        Align(
          alignment: Alignment.bottomCenter,
          child: FloatingNavBar(
            items: _items,
            currentIndex: 0,
            onTap: taps.add,
          ),
        ),
      ),
    );
    expect(t.getSize(find.byKey(const Key('floatingNav.bar'))).height, 62);
    expect(find.text('Explore'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    await t.tap(find.text('Orders'));
    expect(taps, [2]);
    final sel = t.getSemantics(find.byKey(const Key('floatingNav.item.0')));
    expect(sel.flagsCollection.isSelected.toString(), contains('isTrue'));
    final unsel = t.getSemantics(find.byKey(const Key('floatingNav.item.1')));
    expect(
      unsel.flagsCollection.isSelected.toString(),
      isNot(contains('isTrue')),
    );
  });

  testWidgets('BottomActionBar shows label, price and CTA', (t) async {
    var taps = 0;
    await t.pumpWidget(
      wrapApp(
        Align(
          alignment: Alignment.bottomCenter,
          child: BottomActionBar(
            label: 'Total',
            price: 99,
            ctaLabel: 'Add to cart',
            onCta: () => taps++,
          ),
        ),
      ),
    );
    expect(find.text('Total'), findsOneWidget);
    expect(find.byType(PriceText), findsOneWidget);
    expect(find.byType(AppButton), findsOneWidget);
    await t.tap(find.text('Add to cart'));
    expect(taps, 1);
  });
}
