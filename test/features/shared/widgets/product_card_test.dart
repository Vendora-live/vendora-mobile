import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/core/utils/image_url.dart';
import 'package:vendora_mobile/features/shared/widgets/product_card.dart';
import 'test_app.dart';

const _asset = 'assets/images/categories/cat-electronics.jfif';

ProductCard _card(
  ProductCardVariant v, {
  VoidCallback? onTap,
  VoidCallback? onAdd,
}) => ProductCard(
  variant: v,
  name: 'Wireless Headphones with a very long name that wraps to two lines',
  storeName: 'Acme Store',
  price: 1299.5,
  image: const AssetImageSource(_asset),
  onTap: onTap,
  onAdd: onAdd,
);

void main() {
  testWidgets('grid shows store, name and price; tap fires', (t) async {
    var taps = 0;
    await t.pumpWidget(
      wrapApp(
        SizedBox(
          width: 160,
          child: _card(ProductCardVariant.grid, onTap: () => taps++),
        ),
      ),
    );
    expect(find.text('Acme Store'), findsOneWidget);
    expect(find.textContaining('Wireless'), findsOneWidget);
    expect(find.textContaining('1,299.50'), findsOneWidget);
    await t.tap(find.textContaining('Wireless'));
    expect(taps, 1);
  });

  testWidgets('add button only when onAdd given; has tooltip and 48dp target', (
    t,
  ) async {
    await t.pumpWidget(
      wrapApp(SizedBox(width: 160, child: _card(ProductCardVariant.grid))),
    );
    expect(find.byIcon(Icons.add_rounded), findsNothing);

    var adds = 0;
    await t.pumpWidget(
      wrapApp(
        SizedBox(
          width: 160,
          child: _card(ProductCardVariant.grid, onAdd: () => adds++),
        ),
      ),
    );
    expect(find.byType(Tooltip), findsOneWidget);
    final size = t.getSize(find.byKey(const Key('productCard.add')));
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
    await t.tap(find.byKey(const Key('productCard.add')));
    expect(adds, 1);
  });

  testWidgets('rail is 112 wide image and has no add button', (t) async {
    await t.pumpWidget(wrapApp(_card(ProductCardVariant.rail)));
    expect(t.getSize(find.byKey(const Key('productCard.image'))).width, 112);
    expect(find.byIcon(Icons.add_rounded), findsNothing);
  });

  testWidgets('grid image is slightly taller than square (1:1.075)', (t) async {
    await t.pumpWidget(
      wrapApp(SizedBox(width: 160, child: _card(ProductCardVariant.grid))),
    );
    final size = t.getSize(find.byKey(const Key('productCard.image')));
    expect(size.height / size.width, closeTo(1.075, 0.01));
  });

  testWidgets('grid card has 22 radius and a shadow, no border', (t) async {
    await t.pumpWidget(
      wrapApp(SizedBox(width: 160, child: _card(ProductCardVariant.grid))),
    );
    final deco =
        t
                .widget<DecoratedBox>(
                  find.byKey(const Key('productCard.surface')),
                )
                .decoration
            as BoxDecoration;
    expect(deco.borderRadius, BorderRadius.circular(22));
    expect(deco.boxShadow, isNotEmpty);
    expect(deco.border, isNull);
  });

  testWidgets('add button is a 32dp circle', (t) async {
    await t.pumpWidget(
      wrapApp(
        SizedBox(
          width: 160,
          child: _card(ProductCardVariant.grid, onAdd: () {}),
        ),
      ),
    );
    final c = t.widget<Container>(
      find.descendant(
        of: find.byKey(const Key('productCard.add')),
        matching: find.byType(Container),
      ),
    );
    expect(c.constraints!.maxWidth, 32);
    expect((c.decoration! as BoxDecoration).shape, BoxShape.circle);
  });
}
