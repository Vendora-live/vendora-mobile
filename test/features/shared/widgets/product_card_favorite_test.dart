import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/core/theme/vendora_tokens.dart';
import 'package:vendora_mobile/core/utils/image_url.dart';
import 'package:vendora_mobile/features/shared/widgets/product_card.dart';
import 'test_app.dart';

const _asset = 'assets/images/categories/cat-electronics.jfif';
const _heart = Key('productCard.favorite');

ProductCard _card(
  ProductCardVariant v, {
  bool isFavorite = false,
  VoidCallback? onFavorite,
  VoidCallback? onTap,
}) => ProductCard(
  variant: v,
  name: 'Headphones',
  storeName: 'Acme',
  price: 10,
  image: const AssetImageSource(_asset),
  onTap: onTap,
  isFavorite: isFavorite,
  onFavorite: onFavorite,
  favoriteLabel: isFavorite ? 'Remove from favorites' : 'Add to favorites',
);

Widget _host(Widget card) => wrapApp(
  Center(
    child: SizedBox(
      width: card is ProductCard && card.variant == ProductCardVariant.featured
          ? 340
          : 170,
      child: card,
    ),
  ),
);

void main() {
  testWidgets('no heart without onFavorite (backwards compatible)', (t) async {
    for (final v in ProductCardVariant.values) {
      await t.pumpWidget(_host(_card(v)));
      expect(find.byKey(_heart), findsNothing, reason: '$v');
    }
  });

  testWidgets('every variant shows a heart when onFavorite is given', (
    t,
  ) async {
    for (final v in ProductCardVariant.values) {
      await t.pumpWidget(_host(_card(v, onFavorite: () {})));
      expect(find.byKey(_heart), findsOneWidget, reason: '$v');
    }
  });

  testWidgets('heart sits in the top-left corner of the image, 48dp target', (
    t,
  ) async {
    await t.pumpWidget(
      _host(_card(ProductCardVariant.grid, onFavorite: () {})),
    );
    final heart = t.getRect(find.byKey(_heart));
    final image = t.getRect(find.byKey(const Key('productCard.image')));
    expect(heart.width, greaterThanOrEqualTo(48));
    expect(heart.height, greaterThanOrEqualTo(48));
    expect(heart.left, image.left);
    expect(heart.top, image.top);
  });

  testWidgets('tapping the heart toggles, not the card', (t) async {
    var fav = 0, taps = 0;
    await t.pumpWidget(
      _host(
        _card(
          ProductCardVariant.grid,
          onFavorite: () => fav++,
          onTap: () => taps++,
        ),
      ),
    );
    await t.tap(find.byKey(_heart));
    expect(fav, 1);
    expect(taps, 0);
  });

  testWidgets('outline when off, filled favorite token when on', (t) async {
    await t.pumpWidget(
      _host(_card(ProductCardVariant.grid, onFavorite: () {})),
    );
    expect(find.byIcon(Icons.favorite_border_rounded), findsOneWidget);
    expect(find.byIcon(Icons.favorite_rounded), findsNothing);

    await t.pumpWidget(
      _host(
        _card(ProductCardVariant.grid, isFavorite: true, onFavorite: () {}),
      ),
    );
    await t.pumpAndSettle();
    final icon = t.widget<Icon>(find.byIcon(Icons.favorite_rounded));
    expect(icon.color, VendoraTokens.light.favorite);
  });

  testWidgets('semantics: label, button and selected state', (t) async {
    final h = t.ensureSemantics();
    await t.pumpWidget(
      _host(
        _card(ProductCardVariant.grid, isFavorite: true, onFavorite: () {}),
      ),
    );
    await t.pumpAndSettle();
    expect(
      t.getSemantics(find.byKey(_heart)),
      isSemantics(
        label: 'Remove from favorites',
        isButton: true,
        isSelected: true,
        hasSelectedState: true,
        hasTapAction: true,
      ),
    );
    h.dispose();
  });

  testWidgets('turning on pops the heart, then settles at full size', (
    t,
  ) async {
    await t.pumpWidget(
      _host(_card(ProductCardVariant.grid, onFavorite: () {})),
    );
    await t.pumpWidget(
      _host(
        _card(ProductCardVariant.grid, isFavorite: true, onFavorite: () {}),
      ),
    );
    double scale() => t
        .widget<Transform>(
          find.descendant(
            of: find.byKey(_heart),
            matching: find.byKey(const Key('favorite.pop')),
          ),
        )
        .transform
        .storage[0];
    await t.pump(const Duration(milliseconds: 40));
    expect(scale(), lessThan(1));
    await t.pumpAndSettle();
    expect(scale(), closeTo(1, 0.001));
  });

  testWidgets('no pop under reduced motion', (t) async {
    await t.pumpWidget(
      wrapApp(
        Center(
          child: SizedBox(
            width: 170,
            child: _card(ProductCardVariant.grid, onFavorite: () {}),
          ),
        ),
        disableAnimations: true,
      ),
    );
    await t.pumpWidget(
      wrapApp(
        Center(
          child: SizedBox(
            width: 170,
            child: _card(
              ProductCardVariant.grid,
              isFavorite: true,
              onFavorite: () {},
            ),
          ),
        ),
        disableAnimations: true,
      ),
    );
    await t.pump(const Duration(milliseconds: 10));
    final s = t
        .widget<Transform>(find.byKey(const Key('favorite.pop')))
        .transform
        .storage[0];
    expect(s, closeTo(1, 0.001));
  });
}
