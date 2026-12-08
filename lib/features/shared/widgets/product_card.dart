import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/motion.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../../core/utils/image_url.dart';
import 'app_image.dart';
import 'pressable.dart';
import 'price_text.dart';
import 'star_rating.dart';

enum ProductCardVariant { grid, rail, featured }

/// Hero tag of a product image. A product can be on screen more than once at
/// a time (home rail + grid, list), so each context passes its own [scope];
/// the detail gallery receives the exact tag of the card that was tapped, so
/// only that instance flies. Without a scope the tag is `product-<id>-image`.
String productHeroTag(int id, {String? scope}) =>
    scope == null ? 'product-$id-image' : '$scope-product-$id-image';

/// Product card for the 2-column grid, the horizontal rail and the wide
/// featured card (spans 2 grid columns; image left, text right).
/// [onAdd] null hides the quick "+" button (grid and featured).
/// [heroTag] wraps the image in a [Hero] for the card -> detail flight.
class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    this.variant = ProductCardVariant.grid,
    required this.name,
    this.storeName,
    required this.price,
    required this.image,
    this.fallbackAsset,
    this.onTap,
    this.onAdd,
    this.addTooltip,
    this.heroTag,
    this.featuredLabel,
    this.isFavorite = false,
    this.onFavorite,
    this.favoriteLabel,
    this.rating,
    this.reviewCount,
  });

  final ProductCardVariant variant;
  final String name;
  final String? storeName;
  final num price;
  final ImageSource image;
  final String? fallbackAsset;
  final VoidCallback? onTap;
  final VoidCallback? onAdd;
  final String? addTooltip;
  final Object? heroTag;

  /// Small pill above the name on the featured card.
  final String? featuredLabel;

  /// Heart in the top-left corner of the image. [onFavorite] null hides it
  /// (screens that don't know about favourites keep their old look).
  final bool isFavorite;
  final VoidCallback? onFavorite;

  /// Semantic label / tooltip of the heart ("Add to favorites" ...).
  final String? favoriteLabel;

  /// Average review score and count; the row shows only when reviewed.
  final double? rating;
  final int? reviewCount;

  /// "★ 4.5 (6)" under the name, or nothing for an unreviewed product.
  Widget? _ratingRow(BuildContext context) {
    final count = reviewCount ?? 0;
    final avg = rating;
    if (avg == null || count == 0) return null;
    final locale = Localizations.maybeLocaleOf(context)?.toString() ?? 'en';
    final value = NumberFormat.decimalPatternDigits(
      locale: locale,
      decimalDigits: 1,
    ).format(avg);
    return Padding(
      padding: const EdgeInsets.only(top: VendoraTokens.s4),
      child: StarRating.compact(
        key: const Key('productCard.rating'),
        value: avg,
        label: '$value ($count)',
        size: 12,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => switch (variant) {
    ProductCardVariant.grid => _grid(context),
    ProductCardVariant.rail => _rail(context),
    ProductCardVariant.featured => _featured(context),
  };

  Widget _hero(Widget child) =>
      heroTag == null ? child : Hero(tag: heroTag!, child: child);

  /// [image] with the favourite heart pinned to its top-left corner.
  Widget _withHeart(Widget image) => onFavorite == null
      ? image
      : Stack(
          fit: StackFit.passthrough,
          children: [
            image,
            Positioned(
              top: 0,
              left: 0,
              child: FavoriteButton(
                key: const Key('productCard.favorite'),
                isFavorite: isFavorite,
                onPressed: onFavorite!,
                label: favoriteLabel,
              ),
            ),
          ],
        );

  Widget _grid(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(t.radiusCard);
    return Pressable(
      child: DecoratedBox(
        key: const Key('productCard.surface'),
        decoration: BoxDecoration(
          color: t.card,
          borderRadius: radius,
          boxShadow: t.cardShadow,
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(VendoraTokens.s6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(t.radiusImage),
                    // Slightly taller than square (1 : 1.075).
                    child: AspectRatio(
                      aspectRatio: 1 / 1.075,
                      child: _withHeart(
                        _hero(
                          AppImage(
                            key: const Key('productCard.image'),
                            source: image,
                            fallbackAsset: fallbackAsset,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      VendoraTokens.s6,
                      VendoraTokens.s8,
                      VendoraTokens.s6,
                      0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (storeName != null)
                          Text(
                            storeName!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: tt.labelSmall,
                          ),
                        Text(
                          name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: tt.bodySmall!.copyWith(color: t.fg),
                        ),
                        ?_ratingRow(context),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: VendoraTokens.s6),
                    child: Row(
                      children: [
                        Expanded(child: PriceText(price)),
                        if (onAdd != null)
                          _addButton(context)
                        else
                          const SizedBox(height: VendoraTokens.s32),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _addButton(BuildContext context) =>
      _AddButton(onAdd: onAdd!, tooltip: addTooltip);

  Widget _rail(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return Pressable(
      child: SizedBox(
        width: t.railCardImage,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(t.radiusImage),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(t.radiusImage),
                child: _withHeart(
                  _hero(
                    AppImage(
                      key: const Key('productCard.image'),
                      source: image,
                      fallbackAsset: fallbackAsset,
                      width: t.railCardImage,
                      height: t.railCardImage,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: VendoraTokens.s6),
              Text(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: tt.labelMedium!.copyWith(color: t.fg),
              ),
              ?_ratingRow(context),
              const SizedBox(height: VendoraTokens.s4),
              PriceText(price),
            ],
          ),
        ),
      ),
    );
  }

  Widget _featured(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(t.radiusCard);
    final side = t.featuredCardHeight - 2 * VendoraTokens.s6;
    return Pressable(
      child: DecoratedBox(
        key: const Key('productCard.featured'),
        decoration: BoxDecoration(
          color: t.card,
          borderRadius: radius,
          boxShadow: t.cardShadow,
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              height: t.featuredCardHeight,
              child: Padding(
                padding: const EdgeInsets.all(VendoraTokens.s6),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(t.radiusImage),
                      child: SizedBox.square(
                        dimension: side,
                        child: _withHeart(
                          _hero(
                            AppImage(
                              key: const Key('productCard.image'),
                              source: image,
                              fallbackAsset: fallbackAsset,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: VendoraTokens.s12),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(
                          top: VendoraTokens.s6,
                          right: VendoraTokens.s4,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (featuredLabel != null) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: VendoraTokens.s10,
                                  vertical: VendoraTokens.s4,
                                ),
                                decoration: BoxDecoration(
                                  color: t.soft,
                                  borderRadius: BorderRadius.circular(
                                    t.radiusPill,
                                  ),
                                ),
                                child: Text(
                                  featuredLabel!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: tt.labelSmall!.copyWith(
                                    color: t.softFg,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(height: VendoraTokens.s6),
                            ],
                            if (storeName != null)
                              Text(
                                storeName!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: tt.labelSmall,
                              ),
                            Text(
                              name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: tt.titleSmall!.copyWith(color: t.fg),
                            ),
                            ?_ratingRow(context),
                            const Spacer(),
                            Row(
                              children: [
                                Expanded(
                                  child: PriceText(
                                    price,
                                    size: PriceSize.regular,
                                  ),
                                ),
                                if (onAdd != null)
                                  _addButton(context)
                                else
                                  const SizedBox(height: VendoraTokens.s32),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "+" that turns into a check for ~1.2 s after a tap (success feedback),
/// with a light haptic. Still calls [onAdd] on every tap.
class _AddButton extends StatefulWidget {
  const _AddButton({required this.onAdd, this.tooltip});
  final VoidCallback onAdd;
  final String? tooltip;

  @override
  State<_AddButton> createState() => _AddButtonState();
}

class _AddButtonState extends State<_AddButton> {
  static const _hold = Duration(milliseconds: 1200);
  Timer? _timer;
  bool _added = false;

  void _tap() {
    HapticFeedback.lightImpact();
    widget.onAdd();
    _timer?.cancel();
    setState(() => _added = true);
    _timer = Timer(_hold, () {
      if (mounted) setState(() => _added = false);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final dur = reduceMotion(context) ? Duration.zero : VendoraTokens.durBase;
    return Tooltip(
      message: widget.tooltip ?? '',
      child: InkWell(
        key: const Key('productCard.add'),
        onTap: _tap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: t.minTouch,
          height: t.minTouch,
          child: Center(
            child: AnimatedContainer(
              duration: dur,
              curve: VendoraTokens.curveEnter,
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: _added ? t.ok : t.primary,
                shape: BoxShape.circle,
              ),
              child: AnimatedSwitcher(
                duration: dur,
                switchInCurve: VendoraTokens.curvePop,
                switchOutCurve: VendoraTokens.curveExit,
                transitionBuilder: (c, a) => FadeTransition(
                  opacity: a,
                  child: ScaleTransition(scale: a, child: c),
                ),
                child: Icon(
                  _added ? Icons.check_rounded : Icons.add_rounded,
                  key: ValueKey(_added),
                  size: 18,
                  color: t.onPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Round heart button for a product image corner: outline when off, filled
/// with the `favorite` token when on, a small pop when it turns on.
/// The hit area is [VendoraTokens.minTouch] square; the visible disc is 32.
class FavoriteButton extends StatefulWidget {
  const FavoriteButton({
    super.key,
    required this.isFavorite,
    required this.onPressed,
    this.label,
  });

  final bool isFavorite;
  final VoidCallback onPressed;

  /// Semantic label and tooltip, already translated.
  final String? label;

  @override
  State<FavoriteButton> createState() => _FavoriteButtonState();
}

class _FavoriteButtonState extends State<FavoriteButton>
    with SingleTickerProviderStateMixin {
  // 0 -> 1 drives the pop; rests at 1 (full size).
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: VendoraTokens.durBase,
    value: 1,
  );

  @override
  void didUpdateWidget(FavoriteButton old) {
    super.didUpdateWidget(old);
    if (widget.isFavorite && !old.isFavorite && !reduceMotion(context)) {
      _pop.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  void _tap() {
    HapticFeedback.selectionClick();
    widget.onPressed();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final on = widget.isFavorite;
    return Semantics(
      container: true,
      label: widget.label,
      button: true,
      selected: on,
      excludeSemantics: true,
      onTap: _tap,
      child: Tooltip(
        message: widget.label ?? '',
        excludeFromSemantics: true,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: _tap,
            customBorder: const CircleBorder(),
            child: SizedBox.square(
              dimension: t.minTouch,
              child: Center(
                child: AnimatedBuilder(
                  animation: _pop,
                  builder: (_, child) => Transform.scale(
                    key: const Key('favorite.pop'),
                    scale:
                        0.6 +
                        0.4 * VendoraTokens.curvePop.transform(_pop.value),
                    child: child,
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: t.card.withValues(alpha: 0.92),
                      shape: BoxShape.circle,
                    ),
                    child: SizedBox.square(
                      dimension: 32,
                      child: Icon(
                        on
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        size: 18,
                        color: on ? t.favorite : t.muted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
