import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/refund.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/error_retry_view.dart';
import '../../shared/widgets/pressable.dart';
import '../../shared/widgets/price_text.dart';
import '../../shared/widgets/skeleton.dart';
import '../../shared/widgets/staggered_entrance.dart';
import '../common/seller_meta.dart';
import 'refund_sheets.dart';
import 'refund_status_chip.dart';
import 'seller_refunds_provider.dart';
import 'sheet_parts.dart';

/// Store refund requests: the ones that need the seller first (pending, or
/// refused by the payment provider), then the decided ones. Tap a card to
/// approve or reject (`/seller/refunds`).
class SellerRefundsScreen extends ConsumerWidget {
  const SellerRefundsScreen({super.key});

  Future<void> _open(
    BuildContext context,
    WidgetRef ref,
    RefundRequest refund,
  ) async {
    final decision = await showRefundDetailSheet(context, refund: refund);
    if (decision == null || !context.mounted) return;
    final approve = decision == RefundDecision.approve;
    bool? done;
    if (approve) {
      done = await showApproveRefundSheet(context, refund: refund);
    } else {
      done = await showRejectRefundSheet(context, refund: refund);
    }
    if (!context.mounted) return;
    // Also when it failed: the provider's refusal is saved as FAILED.
    if (done == true || approve) ref.invalidate(sellerRefundsProvider);
    if (done != true) return;
    showSellerSnack(
      context,
      (approve
              ? 'seller.refunds.toastApproved'
              : 'seller.refunds.toastRejected')
          .tr(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final refunds = ref.watch(sellerRefundsProvider);
    final t = context.tokens;
    return Scaffold(
      appBar: AppBar(title: Text('seller.refunds.title'.tr())),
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
          onRetry: () => ref.invalidate(sellerRefundsProvider),
        ),
        data: (items) {
          bool open(RefundRequest r) =>
              r.status == RefundStatus.PENDING ||
              r.status == RefundStatus.FAILED;
          final pending = [
            for (final r in items)
              if (open(r)) r,
          ];
          final decided = [
            for (final r in items)
              if (!open(r)) r,
          ];
          return RefreshIndicator(
            color: t.primary,
            onRefresh: () async {
              ref.invalidate(sellerRefundsProvider);
              try {
                await ref.read(sellerRefundsProvider.future);
              } catch (_) {
                // Shown by the error view.
              }
            },
            child: items.isEmpty
                ? LayoutBuilder(
                    builder: (context, constraints) => SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight,
                        ),
                        child: EmptyState(
                          icon: Icons.assignment_return_outlined,
                          title: 'seller.refunds.empty'.tr(),
                          message: 'seller.refunds.emptySub'.tr(),
                        ),
                      ),
                    ),
                  )
                : _RefundList(
                    pending: pending,
                    decided: decided,
                    onOpen: (r) => _open(context, ref, r),
                  ),
          );
        },
      ),
    );
  }
}

class _RefundList extends StatelessWidget {
  const _RefundList({
    required this.pending,
    required this.decided,
    required this.onOpen,
  });

  final List<RefundRequest> pending;
  final List<RefundRequest> decided;
  final ValueChanged<RefundRequest> onOpen;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[
      _SectionHeader('seller.refunds.pending'.tr()),
      if (pending.isEmpty)
        SizedBox(
          height: 260,
          child: EmptyState(
            icon: Icons.check_circle_outline_rounded,
            title: 'seller.refunds.empty'.tr(),
            message: 'seller.refunds.emptySub'.tr(),
          ),
        ),
      for (var i = 0; i < pending.length; i++) _row(i, pending[i]),
      if (decided.isNotEmpty) ...[
        _SectionHeader('seller.refunds.decided'.tr()),
        for (var i = 0; i < decided.length; i++)
          _row(pending.length + i, decided[i]),
      ],
    ];
    return StaggerScope(
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(VendoraTokens.screenPadding),
        itemCount: rows.length,
        separatorBuilder: (_, _) =>
            const SizedBox(height: VendoraTokens.gridGap),
        itemBuilder: (_, i) => rows[i],
      ),
    );
  }

  Widget _row(int index, RefundRequest r) => staggerFirst(
    index: index,
    id: 'refund-${r.id}',
    variant: StaggerVariant.list,
    child: _RefundCard(refund: r, onTap: () => onOpen(r)),
  );
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: VendoraTokens.s8),
    child: Semantics(
      header: true,
      child: Text(
        title,
        style: Theme.of(
          context,
        ).textTheme.titleSmall!.copyWith(color: context.tokens.muted),
      ),
    ),
  );
}

class _RefundCard extends StatelessWidget {
  const _RefundCard({required this.refund, required this.onTap});

  final RefundRequest refund;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final orderId = refund.subOrderId ?? refund.masterOrderId;
    final rejection = refund.rejectionReason;
    final meta = sellerMetaLine(
      context,
      customer: refund.customerName,
      date: refund.createdAt,
    );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(t.radiusCard),
    );
    return Pressable(
      child: Material(
        key: Key('refund-card-${refund.id}'),
        color: t.card,
        shape: shape,
        elevation: 0,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(VendoraTokens.s16),
            decoration: BoxDecoration(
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
                        orderId == null
                            ? refund.productName
                            : 'seller.orders.orderNo'.tr(args: ['$orderId']),
                        style: tt.titleSmall!.copyWith(color: t.fg),
                      ),
                    ),
                    const SizedBox(width: VendoraTokens.s8),
                    RefundStatusChip(status: refund.status),
                  ],
                ),
                const SizedBox(height: VendoraTokens.s6),
                if (orderId != null)
                  Text(
                    refund.productName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: tt.bodyMedium!.copyWith(
                      color: t.fg,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                if (meta != null)
                  Text(
                    meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tt.bodySmall!.copyWith(color: t.muted),
                  ),
                if (refund.reason.isNotEmpty)
                  Text(
                    refund.reason,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: tt.bodySmall!.copyWith(color: t.muted),
                  ),
                const SizedBox(height: VendoraTokens.s8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        rejection ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tt.bodySmall!.copyWith(color: t.muted),
                      ),
                    ),
                    PriceText(refund.refundAmount),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
