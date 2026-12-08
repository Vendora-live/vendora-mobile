import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/app_exception.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../shared/widgets/skeleton.dart';
import '../../shared/widgets/star_rating.dart';
import 'stores_controller.dart';

/// Rating with one decimal in the active locale (4.6 / 4,6).
String formatRating(BuildContext context, double value) {
  final locale = Localizations.maybeLocaleOf(context)?.toString() ?? 'en';
  return NumberFormat('0.0', locale).format(value);
}

/// "128 reviews" / "1 review".
String reviewsCountText(int n) => n == 1
    ? 'stores.reviewsOne'.tr()
    : 'stores.reviewsCount'.tr(namedArgs: {'n': '$n'});

/// Round monogram: the backend sends no store logo, so the first letter on a
/// category-tile colour pair (stable per store id).
class StoreAvatar extends StatelessWidget {
  const StoreAvatar({
    super.key,
    required this.id,
    required this.initial,
    this.size = 52,
  });

  final int id;
  final String initial;
  final double size;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final pair = t.tiles[id % t.tiles.length];
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: pair.bg, shape: BoxShape.circle),
        child: Text(
          initial,
          style:
              (size > 56
                      ? Theme.of(context).textTheme.headlineSmall
                      : Theme.of(context).textTheme.titleLarge)!
                  .copyWith(color: pair.fg),
        ),
      ),
    );
  }
}

/// Star + overall rating + review count for one store; loads the score
/// lazily (one request per built row). A failed score shows nothing.
class StoreRatingLine extends ConsumerWidget {
  const StoreRatingLine({super.key, required this.storeId});

  final int storeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final style = Theme.of(
      context,
    ).textTheme.bodySmall!.copyWith(color: t.muted);
    return ref
        .watch(storeScoreProvider(storeId))
        .when(
          loading: () =>
              const Skeleton(shape: SkeletonShape.line, width: 96, height: 12),
          error: (_, _) => const SizedBox.shrink(),
          data: (s) => s.hasReviews
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    StarRating.compact(
                      value: s.overall,
                      label: formatRating(context, s.overall),
                    ),
                    const SizedBox(width: VendoraTokens.s6),
                    Flexible(
                      child: Text(
                        '(${reviewsCountText(s.totalReviews)})',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: style,
                      ),
                    ),
                  ],
                )
              : Text('stores.noReviewsYet'.tr(), style: style),
        );
  }
}

/// Last row of a paged list while more pages exist. Building it (keyed per
/// page) asks for the next page, so a short first page still fills up; after
/// a failure it shows the error and a retry button instead.
class PagedFooter extends StatefulWidget {
  const PagedFooter({
    super.key,
    required this.loadMoreError,
    required this.onLoadMore,
  });

  final Object? loadMoreError;
  final VoidCallback onLoadMore;

  @override
  State<PagedFooter> createState() => _PagedFooterState();
}

class _PagedFooterState extends State<PagedFooter> {
  @override
  void initState() {
    super.initState();
    if (widget.loadMoreError == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onLoadMore();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final err = widget.loadMoreError;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: VendoraTokens.s16),
      child: Center(
        child: err == null
            ? SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: t.primary,
                ),
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    appExceptionText(err),
                    textAlign: TextAlign.center,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall!.copyWith(color: t.muted),
                  ),
                  TextButton(
                    onPressed: widget.onLoadMore,
                    child: Text('common.retry'.tr()),
                  ),
                ],
              ),
      ),
    );
  }
}
