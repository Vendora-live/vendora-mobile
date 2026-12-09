import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/core/theme/app_colors.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/core/theme/seller_theme.dart';
import 'package:vendora_mobile/core/theme/vendora_tokens.dart';

import 'contrast.dart';

void main() {
  final modes = {'light': VendoraTokens.light, 'dark': VendoraTokens.dark};

  group('contrast >= 4.5:1', () {
    modes.forEach((name, t) {
      test('$name: text on surfaces', () {
        final pairs = <String, (Color, Color)>{
          'fg/bg': (t.fg, t.bg),
          'fg/card': (t.fg, t.card),
          'fg/soft': (t.fg, t.soft),
          'muted/bg': (t.muted, t.bg),
          'muted/card': (t.muted, t.card),
          'muted/soft': (t.muted, t.soft),
          'softFg/soft': (t.softFg, t.soft),
          'onPrimary/primary': (t.onPrimary, t.primary),
          'primary/bg': (t.primary, t.bg),
          'primary/card': (t.primary, t.card),
          'hot/card': (t.hot, t.card),
          'hot/bg': (t.hot, t.bg),
          'ok/card': (t.ok, t.card),
          'ok/bg': (t.ok, t.bg),
          'error/card': (t.error, t.card),
        };
        pairs.forEach((k, v) {
          expect(
            contrastRatio(v.$1, v.$2),
            greaterThanOrEqualTo(4.5),
            reason: '$name $k',
          );
        });
      });

      test('$name: favorite heart (icon) >= 3:1 on card and bg', () {
        expect(contrastRatio(t.favorite, t.card), greaterThanOrEqualTo(3));
        expect(contrastRatio(t.favorite, t.bg), greaterThanOrEqualTo(3));
      });

      test('$name: category tile fg on bg', () {
        expect(t.tiles, hasLength(6));
        for (var i = 0; i < t.tiles.length; i++) {
          expect(
            contrastRatio(t.tiles[i].fg, t.tiles[i].bg),
            greaterThanOrEqualTo(4.5),
            reason: '$name tile ${i + 1}',
          );
        }
      });
    });
  });

  test('spec values (v2 teal)', () {
    final l = VendoraTokens.light, d = VendoraTokens.dark;
    expect(l.bg, const Color(0xFFF6F7F9));
    expect(d.bg, const Color(0xFF16181D));
    expect(l.primary, const Color(0xFF0F766E));
    expect(d.primary, const Color(0xFF2DD4BF));
    expect(l.soft, const Color(0xFFE3F4F1));
    expect(d.soft, const Color(0xFF0F2E2B));
    expect(l.softFg, const Color(0xFF115E59));
    expect(d.softFg, const Color(0xFF99F6E4));
    expect(l.fg, const Color(0xFF14161B));
    expect(l.muted, const Color(0xFF5D6270));
    expect(l.line, const Color(0xFFECEEF2));
    expect(d.card, const Color(0xFF1F2229));
    expect(d.onPrimary, const Color(0xFF16181D));
    expect(l.space, [4, 6, 8, 10, 12, 16, 20, 24, 32]);
    expect(l.radiusCard, 22);
    expect(l.radiusImage, 17);
    expect(l.radiusGallery, 30);
    expect(l.radiusSheet, 24);
    expect(l.radiusInput, 16);
    expect(l.radiusButton, 999);
    expect(l.radiusChip, 999);
    expect(l.radiusQty, 999);
    expect(l.radiusFloatingBar, 999);
    expect(l.radiusPill, 999);
    expect(l.searchBarHeight, 46);
    expect(l.categoryTileSize, 52);
    expect(l.promoHeight, 96);
    expect(l.cartThumb, 68);
    expect(l.floatingBarHeight, 62);
    expect(l.ctaHeight, 54);
    expect(l.minTouch, 48);
    expect(l.cardShadow, isNotEmpty);
    expect(l.cardShadow.first.blurRadius, 16);
    expect(l.cardShadow.first.offset, const Offset(0, 4));
    expect(l.floatingShadow.first.blurRadius, 30);
    expect(l.floatingShadow.first.offset, const Offset(0, 10));
  });

  test('dark neutrals: soft charcoal, bg < card < line (elevation steps)', () {
    final d = VendoraTokens.dark;
    expect(d.line, const Color(0xFF2E323B));
    expect(d.onHot, const Color(0xFF16181D));
    expect(luminance(d.bg), lessThan(luminance(d.card)));
    expect(luminance(d.card), lessThan(luminance(d.line)));
    // Not pure-black harsh: background lifted above #121212-ish floor.
    expect(luminance(d.bg), greaterThan(luminance(const Color(0xFF121212))));
    // Dividers stay visible against cards.
    expect(contrastRatio(d.line, d.card), greaterThanOrEqualTo(1.15));
    // Cards separate from the page.
    expect(contrastRatio(d.card, d.bg), greaterThanOrEqualTo(1.1));
  });

  test('dark: seller accent pairs stay readable on the lifted card', () {
    final t = sellerTheme(AppTheme.dark).extension<VendoraTokens>()!;
    final d = VendoraTokens.dark;
    expect(AppColors.sellerOnAccentDark, d.bg);
    expect(
      contrastRatio(AppColors.sellerAccentDark, d.card),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      contrastRatio(AppColors.sellerAccentDark, d.bg),
      greaterThanOrEqualTo(4.5),
    );
    expect(contrastRatio(t.onPrimary, t.primary), greaterThanOrEqualTo(4.5));
    expect(contrastRatio(t.softFg, t.soft), greaterThanOrEqualTo(4.5));
    expect(contrastRatio(d.onHot, d.hot), greaterThanOrEqualTo(4.5));
    expect(contrastRatio(d.fg, d.line), greaterThanOrEqualTo(4.5));
    expect(contrastRatio(d.muted, d.line), greaterThanOrEqualTo(4.5));
  });

  test('phase 3 tokens: rating star + favorite heart', () {
    final l = VendoraTokens.light, d = VendoraTokens.dark;
    // Light yellow star in both modes (decorative: the number carries the value).
    expect(l.rating, const Color(0xFFFBBF24));
    expect(d.rating, const Color(0xFFFBBF24));
    expect(l.favorite, const Color(0xFFE11D48));
    expect(d.favorite, const Color(0xFFFB7185));
    final c = l.copyWith(rating: Colors.black, favorite: Colors.white);
    expect(c.rating, Colors.black);
    expect(c.favorite, Colors.white);
    expect(l.lerp(d, 1).favorite, d.favorite);
  });

  test('copyWith and lerp', () {
    final c = VendoraTokens.light.copyWith(hot: Colors.black);
    expect(c.hot, Colors.black);
    expect(c.bg, VendoraTokens.light.bg);
    final mid = VendoraTokens.light.lerp(VendoraTokens.dark, 0);
    expect(mid.bg, VendoraTokens.light.bg);
    expect(
      VendoraTokens.light.lerp(VendoraTokens.dark, 1).bg,
      VendoraTokens.dark.bg,
    );
  });

  testWidgets('context.tokens resolves from theme per mode', (tester) async {
    late VendoraTokens got;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.dark,
        home: Builder(
          builder: (c) {
            got = c.tokens;
            return const SizedBox();
          },
        ),
      ),
    );
    expect(got.bg, VendoraTokens.dark.bg);
  });

  test('themes use bundled fonts, 48dp pill buttons', () {
    for (final th in [AppTheme.light, AppTheme.dark]) {
      expect(th.textTheme.titleLarge!.fontFamily, 'VarelaRound');
      expect(th.textTheme.bodyMedium!.fontFamily, 'Nunito');
      expect(th.textTheme.bodyMedium!.fontSize, 14);
      expect(th.extension<VendoraTokens>(), isNotNull);
      expect(th.filledButtonTheme.style!.minimumSize!.resolve({})!.height, 48);
      expect(th.bottomSheetTheme.shape, isA<RoundedRectangleBorder>());
    }
    expect(AppTheme.light.colorScheme.primary, const Color(0xFF0F766E));
    expect(AppTheme.dark.colorScheme.primary, const Color(0xFF2DD4BF));
    final shape = AppTheme.light.filledButtonTheme.style!.shape!.resolve({})!;
    expect(
      (shape as RoundedRectangleBorder).borderRadius,
      BorderRadius.circular(999),
    );
  });
}
