import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/features/shared/widgets/floating_nav_bar.dart';
import 'test_app.dart';

List<FloatingNavItem> _items({int badge = 3}) => [
  const FloatingNavItem(
    icon: Icons.explore_outlined,
    selectedIcon: Icons.explore,
    label: 'Explore',
  ),
  FloatingNavItem(
    icon: Icons.shopping_bag_outlined,
    selectedIcon: Icons.shopping_bag,
    label: 'Cart',
    badgeCount: badge,
  ),
  const FloatingNavItem(icon: Icons.receipt_long_outlined, label: 'Orders'),
  const FloatingNavItem(icon: Icons.person_outline, label: 'Account'),
];

Widget _bar(int index, {int badge = 3}) => Align(
  alignment: Alignment.bottomCenter,
  child: FloatingNavBar(
    items: _items(badge: badge),
    currentIndex: index,
    onTap: (_) {},
  ),
);

const _pill = Key('floatingNav.pill');
double _scale(WidgetTester t) => t
    .widget<ScaleTransition>(find.byKey(const Key('floatingNav.badgeScale.1')))
    .scale
    .value;
double _dx(WidgetTester t, Key k) => t.getCenter(find.byKey(k)).dx;

void main() {
  group('pill', () {
    testWidgets('sits on the selected tab, slides on change', (t) async {
      await t.pumpWidget(wrapApp(_bar(0)));
      expect(
        _dx(t, _pill),
        closeTo(_dx(t, const Key('floatingNav.item.0')), 1),
      );
      await t.pumpWidget(wrapApp(_bar(2)));
      await t.pump(const Duration(milliseconds: 60));
      final mid = _dx(t, _pill);
      expect(mid, greaterThan(_dx(t, const Key('floatingNav.item.0'))));
      expect(mid, lessThan(_dx(t, const Key('floatingNav.item.2'))));
      await t.pumpAndSettle();
      expect(
        _dx(t, _pill),
        closeTo(_dx(t, const Key('floatingNav.item.2')), 1),
      );
    });

    testWidgets('reduced motion: jumps immediately', (t) async {
      await t.pumpWidget(wrapApp(_bar(0), disableAnimations: true));
      await t.pumpWidget(wrapApp(_bar(3), disableAnimations: true));
      await t.pump();
      expect(
        _dx(t, _pill),
        closeTo(_dx(t, const Key('floatingNav.item.3')), 1),
      );
    });
  });

  group('icons', () {
    testWidgets('selected uses filled variant, others outline', (t) async {
      await t.pumpWidget(wrapApp(_bar(0)));
      await t.pumpAndSettle();
      expect(find.byIcon(Icons.explore), findsOneWidget);
      expect(find.byIcon(Icons.explore_outlined), findsNothing);
      expect(find.byIcon(Icons.shopping_bag_outlined), findsOneWidget);
      // No selectedIcon supplied -> same icon when selected.
      await t.pumpWidget(wrapApp(_bar(2)));
      await t.pumpAndSettle();
      expect(find.byIcon(Icons.receipt_long_outlined), findsOneWidget);
      expect(find.byIcon(Icons.explore_outlined), findsOneWidget);
    });
  });

  group('badge bump', () {
    testWidgets('bumps 1 -> 1.25 -> 1 when count increases', (t) async {
      await t.pumpWidget(wrapApp(_bar(0)));
      expect(_scale(t), 1);
      await t.pumpWidget(wrapApp(_bar(0, badge: 4)));
      await t.pump(const Duration(milliseconds: 150));
      expect(_scale(t), closeTo(1.25, 0.02));
      await t.pumpAndSettle();
      expect(_scale(t), 1);
      expect(find.text('4'), findsOneWidget);
    });

    testWidgets('no bump when count is unchanged or decreases', (t) async {
      await t.pumpWidget(wrapApp(_bar(0)));
      await t.pumpWidget(wrapApp(_bar(1)));
      await t.pump(const Duration(milliseconds: 150));
      expect(_scale(t), 1);
      await t.pumpWidget(wrapApp(_bar(1, badge: 2)));
      await t.pump(const Duration(milliseconds: 150));
      expect(_scale(t), 1);
      await t.pumpAndSettle();
    });

    testWidgets('reduced motion: no bump', (t) async {
      await t.pumpWidget(wrapApp(_bar(0), disableAnimations: true));
      await t.pumpWidget(wrapApp(_bar(0, badge: 9), disableAnimations: true));
      await t.pump(const Duration(milliseconds: 150));
      expect(_scale(t), 1);
    });

    testWidgets('disposes cleanly mid-bump', (t) async {
      await t.pumpWidget(wrapApp(_bar(0)));
      await t.pumpWidget(wrapApp(_bar(0, badge: 4)));
      await t.pump(const Duration(milliseconds: 50));
      await t.pumpWidget(wrapApp(const SizedBox()));
    });
  });
}
