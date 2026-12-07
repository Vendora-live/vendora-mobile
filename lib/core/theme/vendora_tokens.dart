import 'package:flutter/material.dart';
import 'motion.dart';

/// Background/foreground pair for one category tile.
@immutable
class TilePair {
  const TilePair(this.bg, this.fg);
  final Color bg;
  final Color fg;

  static TilePair lerp(TilePair a, TilePair b, double t) =>
      TilePair(Color.lerp(a.bg, b.bg, t)!, Color.lerp(a.fg, b.fg, t)!);
}

/// Vendora design tokens (see design-system/vendora/MASTER.md).
/// Read via `context.tokens`.
@immutable
class VendoraTokens extends ThemeExtension<VendoraTokens> {
  const VendoraTokens({
    required this.primary,
    required this.onPrimary,
    required this.bg,
    required this.card,
    required this.soft,
    required this.softFg,
    required this.fg,
    required this.muted,
    required this.line,
    required this.hot,
    required this.onHot,
    required this.ok,
    required this.error,
    required this.rating,
    required this.favorite,
    required this.tiles,
    required this.floatingShadow,
    required this.cardShadow,
  });

  // Colours
  final Color primary;
  final Color onPrimary;
  final Color bg;
  final Color card;
  final Color soft;
  final Color softFg;
  final Color fg;
  final Color muted;
  final Color line;
  final Color hot;
  final Color onHot;
  final Color ok;
  final Color error;

  /// Rating star fill (decorative; the number next to it carries the value).
  final Color rating;

  /// Active favourite heart.
  final Color favorite;

  /// "Verified buyer" badge: white check on a gold box, same in both modes.
  static const Color verifiedBadge = Color(0xFFD4A017);
  static const Color onVerifiedBadge = Color(0xFFFFFFFF);

  /// Six category-tile pairs.
  final List<TilePair> tiles;

  /// Soft shadow for the floating nav / buy bar.
  final List<BoxShadow> floatingShadow;

  /// Soft shadow that replaces the 1px border on cards.
  final List<BoxShadow> cardShadow;

  // Spacing (4-pt scale), identical in both modes.
  final List<double> space = const [4, 6, 8, 10, 12, 16, 20, 24, 32];
  static const double s4 = 4,
      s6 = 6,
      s8 = 8,
      s10 = 10,
      s12 = 12,
      s16 = 16,
      s20 = 20,
      s24 = 24,
      s32 = 32;
  static const double screenPadding = 16;
  static const double gridGap = 10;

  // Motion (see plans/phase-2.md Wave 4). Transform + opacity only.
  static const Duration durPress = Duration(milliseconds: 100);
  static const Duration durFast = Duration(milliseconds: 150);
  static const Duration durBase = Duration(milliseconds: 220);
  static const Duration durEnter = Duration(milliseconds: 380);
  static const Duration stagger = Duration(milliseconds: 60);
  static const Curve curveEnter = Curves.easeOutCubic;
  static const Curve curveExit = Curves.easeInCubic;
  static const Curve curvePop = BackOutCurve(1.4);

  // Radii (v2: pill = stadium)
  double get radiusChip => 999;
  double get radiusQty => 999;
  double get radiusCard => 22;
  double get radiusTile => 999; // category tile is a circle
  double get radiusImage => 17; // image inset inside a card
  double get radiusGallery => 30;
  double get radiusInput => 16;
  double get radiusButton => 999;
  double get radiusSheet => 24;
  double get radiusFloatingBar => 999;
  double get radiusPill => 999;

  // Component sizes (dp)
  double get searchBarHeight => 46;
  double get categoryTileSize => 52;
  double get promoHeight => 96;
  double get railCardImage => 112;
  double get featuredCardHeight => 164;
  double get cartThumb => 68;
  double get galleryHeight => 310;
  double get floatingBarHeight => 62;
  double get ctaHeight => 54;
  double get minTouch => 48;

  static const light = VendoraTokens(
    primary: Color(0xFF0F766E),
    onPrimary: Color(0xFFFFFFFF),
    bg: Color(0xFFF6F7F9),
    card: Color(0xFFFFFFFF),
    soft: Color(0xFFE3F4F1),
    softFg: Color(0xFF115E59),
    fg: Color(0xFF14161B),
    muted: Color(0xFF5D6270),
    line: Color(0xFFECEEF2),
    hot: Color(0xFFC2410C),
    onHot: Color(0xFFFFFFFF),
    ok: Color(0xFF15803D),
    error: Color(0xFFDC2626),
    rating: Color(0xFFFBBF24),
    favorite: Color(0xFFE11D48),
    tiles: [
      TilePair(Color(0xFFE0E7FF), Color(0xFF3730A3)),
      TilePair(Color(0xFFFFEDD5), Color(0xFF9A3412)),
      TilePair(Color(0xFFDCFCE7), Color(0xFF166534)),
      TilePair(Color(0xFFFCE7F3), Color(0xFF9D174D)),
      TilePair(Color(0xFFE0F2FE), Color(0xFF075985)),
      TilePair(Color(0xFFFEF9C3), Color(0xFF854D0E)),
    ],
    floatingShadow: [
      BoxShadow(
        color: Color(0x1F14161B),
        blurRadius: 30,
        offset: Offset(0, 10),
      ),
    ],
    cardShadow: [
      BoxShadow(color: Color(0x0D14161B), blurRadius: 16, offset: Offset(0, 4)),
    ],
  );

  static const dark = VendoraTokens(
    primary: Color(0xFF2DD4BF),
    onPrimary: Color(0xFF0F1115),
    bg: Color(0xFF0F1115),
    card: Color(0xFF181B21),
    soft: Color(0xFF0F2E2B),
    softFg: Color(0xFF99F6E4),
    fg: Color(0xFFF3F4F6),
    muted: Color(0xFFA3A8B4),
    line: Color(0xFF262A32),
    hot: Color(0xFFFB923C),
    onHot: Color(0xFF0F1115),
    ok: Color(0xFF4ADE80),
    error: Color(0xFFF87171),
    rating: Color(0xFFFBBF24),
    favorite: Color(0xFFFB7185),
    tiles: [
      TilePair(Color(0xFF262B5C), Color(0xFFC7D2FE)),
      TilePair(Color(0xFF4A2410), Color(0xFFFED7AA)),
      TilePair(Color(0xFF123822), Color(0xFFBBF7D0)),
      TilePair(Color(0xFF4A1430), Color(0xFFFBCFE8)),
      TilePair(Color(0xFF0C3048), Color(0xFFBAE6FD)),
      TilePair(Color(0xFF3F3510), Color(0xFFFEF08A)),
    ],
    floatingShadow: [
      BoxShadow(
        color: Color(0x66000000),
        blurRadius: 30,
        offset: Offset(0, 10),
      ),
    ],
    cardShadow: [
      BoxShadow(color: Color(0x4D000000), blurRadius: 16, offset: Offset(0, 4)),
    ],
  );

  @override
  VendoraTokens copyWith({
    Color? primary,
    Color? onPrimary,
    Color? bg,
    Color? card,
    Color? soft,
    Color? softFg,
    Color? fg,
    Color? muted,
    Color? line,
    Color? hot,
    Color? onHot,
    Color? ok,
    Color? error,
    Color? rating,
    Color? favorite,
    List<TilePair>? tiles,
    List<BoxShadow>? floatingShadow,
    List<BoxShadow>? cardShadow,
  }) => VendoraTokens(
    primary: primary ?? this.primary,
    onPrimary: onPrimary ?? this.onPrimary,
    bg: bg ?? this.bg,
    card: card ?? this.card,
    soft: soft ?? this.soft,
    softFg: softFg ?? this.softFg,
    fg: fg ?? this.fg,
    muted: muted ?? this.muted,
    line: line ?? this.line,
    hot: hot ?? this.hot,
    onHot: onHot ?? this.onHot,
    ok: ok ?? this.ok,
    error: error ?? this.error,
    rating: rating ?? this.rating,
    favorite: favorite ?? this.favorite,
    tiles: tiles ?? this.tiles,
    floatingShadow: floatingShadow ?? this.floatingShadow,
    cardShadow: cardShadow ?? this.cardShadow,
  );

  @override
  VendoraTokens lerp(ThemeExtension<VendoraTokens>? other, double t) {
    if (other is! VendoraTokens) return this;
    return VendoraTokens(
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      bg: Color.lerp(bg, other.bg, t)!,
      card: Color.lerp(card, other.card, t)!,
      soft: Color.lerp(soft, other.soft, t)!,
      softFg: Color.lerp(softFg, other.softFg, t)!,
      fg: Color.lerp(fg, other.fg, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      line: Color.lerp(line, other.line, t)!,
      hot: Color.lerp(hot, other.hot, t)!,
      onHot: Color.lerp(onHot, other.onHot, t)!,
      ok: Color.lerp(ok, other.ok, t)!,
      error: Color.lerp(error, other.error, t)!,
      rating: Color.lerp(rating, other.rating, t)!,
      favorite: Color.lerp(favorite, other.favorite, t)!,
      tiles: [
        for (var i = 0; i < tiles.length; i++)
          TilePair.lerp(tiles[i], other.tiles[i], t),
      ],
      floatingShadow: BoxShadow.lerpList(
        floatingShadow,
        other.floatingShadow,
        t,
      )!,
      cardShadow: BoxShadow.lerpList(cardShadow, other.cardShadow, t)!,
    );
  }
}

extension VendoraTokensContext on BuildContext {
  VendoraTokens get tokens => Theme.of(this).extension<VendoraTokens>()!;
}
