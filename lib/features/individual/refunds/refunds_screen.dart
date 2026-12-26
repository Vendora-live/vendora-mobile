import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/refund.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/error_retry_view.dart';
import '../../shared/widgets/price_text.dart';
import '../../shared/widgets/skeleton.dart';
import '../../shared/widgets/staggered_entrance.dart';
import 'refund_status_badge.dart';
import 'refunds_controller.dart';

/// Paged "My refunds" list (`/individual/refunds`).
class RefundsScreen extends ConsumerWidget {
  const RefundsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final refunds = ref.watch(myRefundsProvider);
    final controller = ref.read(myRefundsProvider.notifier);
    final t = context.tokens;

    return Scaffold(
      appBar: AppBar(title: Text('refunds.title'.tr())),
      body: refunds.when(
        loading: () => ListView.separated(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.all(VendoraTokens.screenPadding),
          itemCount: 5,
          separatorBuilder: (_, _) =>
              const SizedBox(height: VendoraTokens.gridGap),
          itemBuilder: (_, _) => const Skeleton(shape: SkeletonShape.listTile),
        ),
        error: (e, _) => ErrorRetryView(
          error: e,
          onRetry: () => ref.invalidate(myRefundsProvider),
        ),
        data: (state) => RefreshIndicator(
          color: t.primary,
          onRefresh: controller.refresh,
          child: state.items.isEmpty
              ? LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: EmptyState(
                        icon: Icons.assignment_return_outlined,
                        title: 'refunds.empty'.tr(),
                        message: 'refunds.emptyHint'.tr(),
                      ),
                    ),
                  ),
                )
              : StaggerScope(
                  child: NotificationListener<ScrollNotification>(
                    onNotification: (n) {
                      if (n.metrics.extentAfter < 200) controller.loadMore();
                      return false;
                    },
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(
                        VendoraTokens.screenPadding,
                      ),
                      itemCount: state.items.length + (state.hasMore ? 1 : 0),
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: VendoraTokens.gridGap),
                      itemBuilder: (context, i) {
                        if (i == state.items.length) {
                          return _Footer(
                            key: ValueKey(state.nextPage),
                            state: state,
                            onRetry: controller.loadMore,
                          );
                        }
                        return staggerFirst(
                          index: i,
                          id: 'refund-${state.items[i].id}',
                          variant: StaggerVariant.list,
                          child: _RefundCard(refund: state.items[i]),
                        );
                      },
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

/// Bottom list item while more pages exist: building it requests the next
/// page; after a failure it shows a retry button instead.
class _Footer extends StatefulWidget {
  final RefundsState state;
  final VoidCallback onRetry;
  const _Footer({super.key, required this.state, required this.onRetry});

  @override
  State<_Footer> createState() => _FooterState();
}

class _FooterState extends State<_Footer> {
  @override
  void initState() {
    super.initState();
    if (widget.state.loadMoreError == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onRetry();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.state.loadMoreError != null) {
      return Center(
        child: TextButton.icon(
          key: const Key('refunds-load-more-retry'),
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: widget.onRetry,
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: Text('common.retry'.tr()),
        ),
      );
    }
    return const Skeleton(shape: SkeletonShape.listTile);
  }
}

class _RefundCard extends StatelessWidget {
  final RefundRequest refund;
  const _RefundCard({required this.refund});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final rejection = refund.rejectionReason;
    final orderId = refund.masterOrderId ?? refund.subOrderId;
    return Container(
      key: Key('refund-card-${refund.id}'),
      width: double.infinity,
      padding: const EdgeInsets.all(VendoraTokens.s16),
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(t.radiusCard),
        boxShadow: t.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  refund.productName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: tt.titleSmall!.copyWith(color: t.fg),
                ),
              ),
              const SizedBox(width: VendoraTokens.s8),
              RefundStatusBadge(status: refund.status),
            ],
          ),
          const SizedBox(height: VendoraTokens.s4),
          Text(
            [
              refund.storeName,
              if (orderId != null) 'orders.orderNumber'.tr(args: ['$orderId']),
            ].join(' · '),
            style: tt.bodySmall!.copyWith(color: t.muted),
          ),
          const SizedBox(height: VendoraTokens.s8),
          PriceText(refund.refundAmount),
          if (refund.reason.isNotEmpty) ...[
            const SizedBox(height: VendoraTokens.s8),
            Text(refund.reason, style: tt.bodyMedium!.copyWith(color: t.fg)),
          ],
          if (rejection != null && rejection.isNotEmpty) ...[
            const SizedBox(height: VendoraTokens.s8),
            _Note(
              icon: Icons.info_outline_rounded,
              color: t.error,
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '${'refunds.sellerNote'.tr()} ',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    TextSpan(text: rejection),
                  ],
                ),
                style: tt.bodySmall!.copyWith(color: t.fg),
              ),
            ),
          ],
          if (refund.status == RefundStatus.APPROVED) ...[
            const SizedBox(height: VendoraTokens.s8),
            _Note(
              icon: Icons.schedule_rounded,
              color: t.ok,
              child: Text(
                'refunds.approvedNote'.tr(),
                style: tt.bodySmall!.copyWith(color: t.fg),
              ),
            ),
          ],
          if (refund.status == RefundStatus.REFUNDED) ...[
            const SizedBox(height: VendoraTokens.s8),
            _Note(
              icon: Icons.credit_card_rounded,
              color: t.ok,
              child: Text(
                'refunds.refundedNote'.tr(),
                style: tt.bodySmall!.copyWith(color: t.fg),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Widget child;
  const _Note({required this.icon, required this.color, required this.child});

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ExcludeSemantics(child: Icon(icon, size: 16, color: color)),
      const SizedBox(width: VendoraTokens.s6),
      Expanded(child: child),
    ],
  );
}
