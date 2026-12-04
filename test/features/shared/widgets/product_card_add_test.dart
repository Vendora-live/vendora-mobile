import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/core/utils/image_url.dart';
import 'package:vendora_mobile/features/shared/widgets/product_card.dart';
import 'test_app.dart';

const _add = Key('productCard.add');

Widget _card(VoidCallback? onAdd) => Center(
  child: SizedBox(
    width: 170,
    child: ProductCard(
      name: 'Lamp',
      price: 10,
      image: const AssetImageSource('assets/logo.png'),
      onAdd: onAdd,
    ),
  ),
);

void main() {
  final haptics = <String>[];
  setUp(() {
    haptics.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'HapticFeedback.vibrate') {
            haptics.add(call.arguments as String);
          }
          return null;
        });
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  testWidgets('tap: calls onAdd, light haptic, plus -> check -> plus', (
    t,
  ) async {
    var adds = 0;
    await t.pumpWidget(wrapApp(_card(() => adds++)));
    expect(find.byIcon(Icons.add_rounded), findsOneWidget);
    await t.tap(find.byKey(_add));
    expect(adds, 1);
    expect(haptics, ['HapticFeedbackType.lightImpact']);
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    expect(find.byIcon(Icons.add_rounded), findsNothing);
    await t.pump(const Duration(milliseconds: 1300));
    await t.pumpAndSettle();
    expect(find.byIcon(Icons.add_rounded), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsNothing);
  });

  testWidgets('reduced motion: check shown immediately, still reverts', (
    t,
  ) async {
    await t.pumpWidget(wrapApp(_card(() {}), disableAnimations: true));
    await t.tap(find.byKey(_add));
    await t.pump();
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    expect(find.byIcon(Icons.add_rounded), findsNothing);
    await t.pump(const Duration(milliseconds: 1300));
    expect(find.byIcon(Icons.add_rounded), findsOneWidget);
  });

  testWidgets('disposing while the check is shown leaves no pending timer', (
    t,
  ) async {
    await t.pumpWidget(wrapApp(_card(() {})));
    await t.tap(find.byKey(_add));
    await t.pump(const Duration(milliseconds: 100));
    await t.pumpWidget(wrapApp(const SizedBox()));
  });

  testWidgets('no onAdd: no add button', (t) async {
    await t.pumpWidget(wrapApp(_card(null)));
    expect(find.byKey(_add), findsNothing);
  });
}
