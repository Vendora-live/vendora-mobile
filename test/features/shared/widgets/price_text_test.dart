import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/features/shared/widgets/price_text.dart';
import 'test_app.dart';

void main() {
  testWidgets('EN formats 1,299.50 with symbol', (t) async {
    await t.pumpWidget(
      wrapApp(const PriceText(1299.5), locale: const Locale('en')),
    );
    expect(find.text('₺1,299.50'), findsOneWidget);
  });

  testWidgets('TR formats with Turkish separators and symbol', (t) async {
    await t.pumpWidget(
      wrapApp(const PriceText(1299.5), locale: const Locale('tr')),
    );
    expect(find.text('₺1.299,50'), findsOneWidget);
  });

  testWidgets('sizes map to different font sizes', (t) async {
    await t.pumpWidget(
      wrapApp(
        const Column(
          children: [
            PriceText(1, size: PriceSize.small, key: Key('s')),
            PriceText(1, key: Key('r')),
            PriceText(1, size: PriceSize.large, key: Key('l')),
          ],
        ),
      ),
    );
    double fs(String k) => t
        .widget<Text>(
          find.descendant(of: find.byKey(Key(k)), matching: find.byType(Text)),
        )
        .style!
        .fontSize!;
    expect(fs('s'), 13);
    expect(fs('r'), 14);
    expect(fs('l'), 22);
  });
}
