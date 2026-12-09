import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/models/order.dart';
import '../../../core/theme/motion.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../individual/orders/order_date.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/error_retry_view.dart';
import '../../shared/widgets/paged_footer.dart';
import '../../shared/widgets/price_text.dart';
import '../../shared/widgets/pressable.dart';
import '../../shared/widgets/skeleton.dart';
import '../../shared/widgets/staggered_entrance.dart';
import '../../shared/widgets/status_badge.dart';
import 'seller_order_format.dart';
import 'seller_orders_controller.dart';

/// Seller orders tab: To ship (PAID) / Shipped / All, filtered on the client
/// from the paged store orders.
class SellerOrdersScreen extends ConsumerStatefulWidget {
  const SellerOrdersScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  ConsumerState<SellerOrdersScreen> createState() => _SellerOrdersScreenState();
}

class _SellerOrdersScreenState extends ConsumerState<SellerOrdersScreen> {
  late int _tab = widget.initialTab.clamp(0, 2);

  bool _matches(Order o) => switch (_tab) {
    0 => o.status == OrderStatus.PAID,
    1 => o.status == OrderStatus.SHIPPED,
    _ => true,
  };

  @override
  Widget build(BuildContext context) {
    final orders = ref.watch(sellerOrdersProvider);
    final tt = Theme.of(context).textTheme;
    final t = context.tokens;

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              VendoraTokens.screenPadding,
              VendoraTokens.s16,
              VendoraTokens.screenPadding,
              VendoraTokens.s12,
            ),
            child: Text(
              'seller.orders.title'.tr(),
              style: tt.headlineSmall!.copyWith(color: t.fg),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: VendoraTokens.screenPadding,
            ),
            child: _SegTabs(
              selected: _tab,
              labels: [
                'seller.orders.tabShip'.tr(),
                'seller.orders.tabShipped'.tr(),
                'seller.orders.tabAll'.tr(),
              ],
              onChanged: (i) => setState(() => _tab = i),
            ),
          ),
          const SizedBox(height: VendoraTokens.s12),
          Expanded(
            child: orders.when(
              loading: () => ListView.separated(
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.all(VendoraTokens.screenPadding),
                itemCount: 6,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: VendoraTokens.gridGap),
                itemBuilder: (_, _) =>
                    const Skeleton(shape: SkeletonShape.listTile),
              ),
              error: (e, _) => ErrorRetryView(
                error: e,
                onRetry: () => ref.invalidate(sellerOrdersProvider),
              ),
              data: (state) => AnimatedSwitcher(
                duration: reduceMotion(context)
                    ? Duration.zero
                    : VendoraTokens.durFast,
                child: KeyedSubtree(
                  key: ValueKey(_tab),
                  child: _buildList(state),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildList(SellerOrdersState state) {
    final controller = ref.read(sellerOrdersProvider.notifier);
    final visible = state.items.where(_matches).toList();
    // An empty filtered page with more pages left keeps loading instead of
    // claiming there is nothing.
    if (visible.isEmpty && !state.hasMore) return _buildEmpty();

    return RefreshIndicator(
      color: context.tokens.primary,
      onRefresh: () async {
        ref.invalidate(sellerOrdersProvider);
        try {
          await ref.read(sellerOrdersProvider.future);
        } catch (_) {
          // Shown through the AsyncValue.
        }
      },
      child: StaggerScope(
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            VendoraTokens.screenPadding,
            0,
            VendoraTokens.screenPadding,
            96,
          ),
          itemCount: visible.length + (state.hasMore ? 1 : 0),
          separatorBuilder: (_, _) =>
              const SizedBox(height: VendoraTokens.gridGap),
          itemBuilder: (context, i) {
            if (i == visible.length) {
              return PagedFooter(
                key: ValueKey(state.nextPage),
                onLoadMore: controller.loadMore,
                hasError: state.loadMoreError != null,
              );
            }
            return staggerFirst(
              index: i,
              id: 'seller-order-${visible[i].id}',
              variant: StaggerVariant.list,
              child: _OrderCard(order: visible[i]),
            );
          },
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    final (icon, title, message) = switch (_tab) {
      0 => (
        Icons.check_circle_outline_rounded,
        'seller.orders.emptyShip'.tr(),
        'seller.orders.emptyShipSub'.tr(),
      ),
      1 => (
        Icons.local_shipping_outlined,
        'seller.orders.emptyShipped'.tr(),
        null,
      ),
      _ => (Icons.inventory_2_outlined, 'seller.orders.emptyAll'.tr(), null),
    };
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: EmptyState(icon: icon, title: title, message: message),
        ),
      ),
    );
  }
}

/// Segmented control whose pill indicator slides between the tabs.
class _SegTabs extends StatelessWidget {
  const _SegTabs({
    required this.selected,
    required this.labels,
    required this.onChanged,
  });

  final int selected;
  final List<String> labels;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final duration = reduceMotion(context)
        ? Duration.zero
        : VendoraTokens.durBase;
    return Container(
      height: t.minTouch + 8,
      padding: const EdgeInsets.all(VendoraTokens.s4),
      decoration: BoxDecoration(
        color: t.soft,
        borderRadius: BorderRadius.circular(t.radiusPill),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: duration,
            curve: VendoraTokens.curveEnter,
            alignment: Alignment(
              labels.length == 1 ? 0 : -1 + 2 * selected / (labels.length - 1),
              0,
            ),
            child: FractionallySizedBox(
              widthFactor: 1 / labels.length,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: t.primary,
                  borderRadius: BorderRadius.circular(t.radiusPill),
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (var i = 0; i < labels.length; i++)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == selected,
                    excludeSemantics: true,
                    label: labels[i],
                    child: GestureDetector(
                      key: Key('seller-tab-$i'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onChanged(i),
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: duration,
                          style: tt.labelLarge!.copyWith(
                            fontWeight: FontWeight.w800,
                            color: i == selected ? t.onPrimary : t.softFg,
                          ),
                          child: Text(
                            labels[i],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return Pressable(
      child: Material(
        key: Key('seller-order-card-${order.id}'),
        color: t.card,
        borderRadius: BorderRadius.circular(t.radiusCard),
        child: InkWell(
          borderRadius: BorderRadius.circular(t.radiusCard),
          onTap: () => context.push('/seller/orders/${order.id}', extra: order),
          child: Container(
            constraints: BoxConstraints(minHeight: t.minTouch),
            padding: const EdgeInsets.all(VendoraTokens.s16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(t.radiusCard),
              boxShadow: t.cardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'seller.orders.orderNo'.tr(args: ['${order.id}']),
                        style: tt.titleSmall!.copyWith(color: t.fg),
                      ),
                    ),
                    StatusBadge(status: order.status),
                  ],
                ),
                if (order.customerName?.trim().isNotEmpty ?? false) ...[
                  const SizedBox(height: VendoraTokens.s4),
                  Text(
                    order.customerName!.trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tt.bodyMedium!.copyWith(
                      color: t.fg,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
                const SizedBox(height: VendoraTokens.s4),
                Text(
                  sellerItemCount(order.allItems.length),
                  style: tt.bodyMedium!.copyWith(color: t.muted),
                ),
                const SizedBox(height: VendoraTokens.s8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      formatOrderDate(context, order.createdAt),
                      style: tt.bodySmall!.copyWith(color: t.muted),
                    ),
                    PriceText(order.grandTotal, size: PriceSize.regular),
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
