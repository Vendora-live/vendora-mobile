import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/models/store.dart';
import '../../../core/models/store_summary.dart';
import '../../../core/theme/motion.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../shared/notifications/notification_bell.dart';
import '../../shared/widgets/error_retry_view.dart';
import '../../shared/widgets/pressable.dart';
import '../../shared/widgets/price_text.dart';
import '../../shared/widgets/skeleton.dart';
import '../../shared/widgets/staggered_entrance.dart';
import '../../shared/widgets/value_switcher.dart';
import 'today_provider.dart';

/// Seller home (`/seller/today`): today's sales, the store score and the
/// things that need the seller's attention, each one tap away.
class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref
      ..invalidate(sellerSummaryProvider)
      ..invalidate(sellerStoreProvider)
      ..invalidate(sellerScoreProvider);
    try {
      await ref.read(sellerSummaryProvider.future);
    } catch (_) {
      // Shown by the error view.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(sellerSummaryProvider);
    // Store name / score are decoration: when they fail the cards stay.
    final store = ref.watch(sellerStoreProvider).asData?.value;
    final score = ref.watch(sellerScoreProvider).asData?.value;

    return SafeArea(
      bottom: false,
      child: summary.when(
        loading: () => const _TodaySkeleton(),
        error: (e, _) => ErrorRetryView(error: e, onRetry: () => _refresh(ref)),
        data: (s) => RefreshIndicator(
          color: context.tokens.primary,
          onRefresh: () => _refresh(ref),
          child: StaggerScope(
            child: _TodayBody(summary: s, store: store, score: score),
          ),
        ),
      ),
    );
  }
}

class _TodayBody extends StatelessWidget {
  const _TodayBody({
    required this.summary,
    required this.store,
    required this.score,
  });

  final StoreSummary summary;
  final Store? store;
  final StoreScore? score;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final cards = _cards(context);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        VendoraTokens.screenPadding,
        VendoraTokens.s16,
        VendoraTokens.screenPadding,
        VendoraTokens.s24,
      ),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'seller.today.title'.tr(),
                style: tt.headlineSmall!.copyWith(
                  fontWeight: FontWeight.w800,
                  color: t.fg,
                ),
              ),
            ),
            const NotificationBell(location: '/seller/notifications'),
          ],
        ),
        if (store != null && store!.name.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: VendoraTokens.s4),
            child: Text(
              store!.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: tt.bodyMedium!.copyWith(color: t.muted),
            ),
          ),
        const SizedBox(height: VendoraTokens.s16),
        StaggeredEntrance(
          index: 0,
          id: 'hero',
          variant: StaggerVariant.list,
          child: _Hero(sales: summary.todaySales, score: score),
        ),
        const SizedBox(height: VendoraTokens.s24),
        Text(
          'seller.today.needsYou'.tr(),
          style: tt.titleSmall!.copyWith(
            fontWeight: FontWeight.w800,
            color: t.muted,
          ),
        ),
        const SizedBox(height: VendoraTokens.s12),
        for (var i = 0; i < cards.length; i++) ...[
          StaggeredEntrance(
            index: i + 1,
            id: cards[i].key,
            variant: StaggerVariant.list,
            child: _NeedCard(data: cards[i]),
          ),
          if (i < cards.length - 1)
            const SizedBox(height: VendoraTokens.gridGap),
        ],
      ],
    );
  }

  List<_CardData> _cards(BuildContext context) => [
    _CardData(
      key: 'ship',
      icon: Icons.inventory_2_rounded,
      title: 'seller.today.shipTitle',
      waiting: 'seller.today.shipN',
      none: 'seller.today.shipNone',
      count: summary.toShip,
      onTap: () => context.go('/seller/orders?tab=0'),
    ),
    _CardData(
      key: 'refund',
      icon: Icons.assignment_return_rounded,
      title: 'seller.today.refundTitle',
      waiting: 'seller.today.refundN',
      none: 'seller.today.refundNone',
      count: summary.pendingRefunds,
      onTap: () => context.push('/seller/refunds'),
    ),
    _CardData(
      key: 'question',
      icon: Icons.chat_bubble_rounded,
      title: 'seller.today.questionTitle',
      waiting: 'seller.today.questionN',
      none: 'seller.today.questionNone',
      count: summary.unansweredQuestions,
      onTap: () => context.push('/seller/questions?tab=0'),
    ),
    _CardData(
      key: 'low',
      icon: Icons.warning_amber_rounded,
      title: 'seller.today.lowTitle',
      waiting: 'seller.today.lowN',
      none: 'seller.today.lowNone',
      count: summary.lowStock,
      isError: true,
      onTap: () => context.go('/seller/products?filter=low'),
    ),
    _CardData(
      key: 'review',
      icon: Icons.star_rounded,
      title: 'seller.today.reviewTitle',
      subtitle: score == null
          ? null
          : 'seller.today.storeReviews'.tr(args: ['${score!.totalReviews}']),
      onTap: () => context.push('/seller/reviews'),
    ),
  ];
}

class _CardData {
  const _CardData({
    required this.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.waiting,
    this.none,
    this.count,
    this.subtitle,
    this.isError = false,
  });

  final String key;
  final IconData icon;
  final String title;
  final String? waiting;
  final String? none;

  /// Null for the reviews card, which has no count.
  final int? count;
  final String? subtitle;
  final bool isError;
  final VoidCallback onTap;
}

BoxDecoration _cardDecoration(VendoraTokens t) => BoxDecoration(
  color: t.card,
  borderRadius: BorderRadius.circular(t.radiusCard),
  boxShadow: t.cardShadow,
);

class _Hero extends StatelessWidget {
  const _Hero({required this.sales, required this.score});

  final double sales;
  final StoreScore? score;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final locale = Localizations.maybeLocaleOf(context)?.toString() ?? 'en';
    final animate = !reduceMotion(context);
    return DecoratedBox(
      decoration: _cardDecoration(t),
      child: Padding(
        padding: const EdgeInsets.all(VendoraTokens.s20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'seller.today.salesToday'.tr(),
              style: tt.labelLarge!.copyWith(
                color: t.muted,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: VendoraTokens.s6),
            // Counts up from 0 on the first load, then between values on refresh.
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: sales),
              duration: animate
                  ? const Duration(milliseconds: 900)
                  : Duration.zero,
              curve: VendoraTokens.curveEnter,
              builder: (_, v, _) => FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: PriceText(v, size: PriceSize.large),
              ),
            ),
            if (score != null) ...[
              const SizedBox(height: VendoraTokens.s12),
              Divider(height: 1, color: t.line),
              Pressable(
                child: InkWell(
                  key: const Key('today-score'),
                  borderRadius: BorderRadius.circular(t.radiusInput),
                  onTap: () => context.push('/seller/reviews?tab=1'),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: t.minTouch),
                    child: Row(
                      children: [
                        Icon(Icons.star_rounded, size: 20, color: t.rating),
                        const SizedBox(width: VendoraTokens.s6),
                        Text(
                          NumberFormat('0.0', locale).format(score!.overall),
                          style: tt.titleSmall!.copyWith(
                            fontWeight: FontWeight.w800,
                            color: t.fg,
                          ),
                        ),
                        const SizedBox(width: VendoraTokens.s6),
                        Expanded(
                          child: Text(
                            '· ${'seller.today.storeReviews'.tr(args: ['${score!.totalReviews}'])}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: tt.bodyMedium!.copyWith(color: t.muted),
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, color: t.muted),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _NeedCard extends StatelessWidget {
  const _NeedCard({required this.data});

  final _CardData data;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final count = data.count;
    final calm = count == 0;
    final tone = data.isError ? t.error : t.primary;
    final onTone = data.isError ? cs.onError : t.onPrimary;
    final tileBg = calm ? t.line : tone.withValues(alpha: 0.14);
    final tileFg = calm ? t.muted : tone;
    final subtitle =
        data.subtitle ??
        (count == null
            ? null
            : calm
            ? data.none!.tr()
            : data.waiting!.tr(args: ['$count']));

    return Pressable(
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: _cardDecoration(t),
          child: InkWell(
            key: Key('today-card-${data.key}'),
            borderRadius: BorderRadius.circular(t.radiusCard),
            onTap: data.onTap,
            child: Padding(
              padding: const EdgeInsets.all(VendoraTokens.s16),
              child: Row(
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: tileBg,
                      shape: BoxShape.circle,
                    ),
                    child: SizedBox.square(
                      dimension: t.minTouch,
                      child: Icon(
                        calm ? Icons.check_rounded : data.icon,
                        color: tileFg,
                      ),
                    ),
                  ),
                  const SizedBox(width: VendoraTokens.s12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          data.title.tr(),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: tt.titleSmall!.copyWith(
                            fontWeight: FontWeight.w800,
                            color: t.fg,
                          ),
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: VendoraTokens.s4),
                          Text(
                            subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: tt.bodySmall!.copyWith(color: t.muted),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (count != null && !calm) ...[
                    const SizedBox(width: VendoraTokens.s8),
                    DecoratedBox(
                      key: Key('today-count-${data.key}'),
                      decoration: BoxDecoration(
                        color: tone,
                        borderRadius: BorderRadius.circular(t.radiusPill),
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minWidth: 28),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: VendoraTokens.s10,
                            vertical: VendoraTokens.s4,
                          ),
                          child: ValueSwitcher(
                            valueKey: count,
                            child: Text(
                              '$count',
                              textAlign: TextAlign.center,
                              style: tt.labelLarge!.copyWith(
                                fontWeight: FontWeight.w800,
                                color: onTone,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (calm) SizedBox.shrink(key: Key('today-calm-${data.key}')),
                  Icon(Icons.chevron_right_rounded, color: t.muted),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TodaySkeleton extends StatelessWidget {
  const _TodaySkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(VendoraTokens.screenPadding),
      children: [
        const Skeleton(shape: SkeletonShape.line, width: 120, height: 24),
        const SizedBox(height: VendoraTokens.s16),
        const Skeleton(height: 120),
        const SizedBox(height: VendoraTokens.s24),
        for (var i = 0; i < 5; i++) ...[
          const Skeleton(height: 80),
          const SizedBox(height: VendoraTokens.gridGap),
        ],
      ],
    );
  }
}
