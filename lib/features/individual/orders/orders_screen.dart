import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/models/order.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../shared/widgets/app_image.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/error_retry_view.dart';
import '../../shared/widgets/price_text.dart';
import '../../shared/widgets/pressable.dart';
import '../../shared/widgets/skeleton.dart';
import '../../shared/widgets/staggered_entrance.dart';
import '../../shared/widgets/status_badge.dart';
import 'order_date.dart';
import 'orders_controller.dart';

const double _thumbSize = 48;
const int _maxThumbs = 3;

class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(ordersProvider);
    final controller = ref.read(ordersProvider.notifier);
    final t = context.tokens;

    return Scaffold(
      appBar: AppBar(title: Text('orders.title'.tr())),
      body: orders.when(
        loading: () => ListView.separated(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.all(VendoraTokens.screenPadding),
          itemCount: 6,
          separatorBuilder: (_, _) =>
              const SizedBox(height: VendoraTokens.gridGap),
          itemBuilder: (_, _) => const Skeleton(shape: SkeletonShape.listTile),
        ),
        error: (e, _) => ErrorRetryView(
          error: e,
          onRetry: () => ref.invalidate(ordersProvider),
        ),
        data: (state) => RefreshIndicator(
          color: t.primary,
          onRefresh: controller.refresh,
          child: state.items.isEmpty
              ? _buildEmpty()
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
                          id: 'order-${state.items[i].id}',
                          variant: StaggerVariant.list,
                          child: _OrderCard(order: state.items[i]),
                        );
                      },
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: EmptyState(
            icon: Icons.receipt_long_rounded,
            title: 'orders.noOrders'.tr(),
            message: 'orders.noOrdersHint'.tr(),
          ),
        ),
      ),
    );
  }
}

/// Bottom list item while more pages exist. Building it (keyed per page)
/// requests the next page, so a first page shorter than the viewport still
/// fills up; after a failure it shows a retry button instead.
class _Footer extends StatefulWidget {
  final OrdersState state;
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
    final state = widget.state;
    if (state.loadMoreError != null) {
      return Center(
        child: TextButton.icon(
          key: const Key('orders-load-more-retry'),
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

class _OrderCard extends StatelessWidget {
  final Order order;
  const _OrderCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final thumbs = order.allItems.take(_maxThumbs).toList();

    return Pressable(
      child: Material(
        key: Key('order-card-${order.id}'),
        color: t.card,
        borderRadius: BorderRadius.circular(t.radiusCard),
        child: InkWell(
          borderRadius: BorderRadius.circular(t.radiusCard),
          onTap: () => context.push('/individual/orders/${order.id}'),
          child: Container(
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'orders.orderNumber'.tr(args: ['${order.id}']),
                            style: tt.titleSmall!.copyWith(color: t.fg),
                          ),
                          const SizedBox(height: VendoraTokens.s4),
                          Text(
                            formatOrderDate(context, order.createdAt),
                            style: tt.bodySmall!.copyWith(color: t.muted),
                          ),
                        ],
                      ),
                    ),
                    StatusBadge(status: order.status),
                  ],
                ),
                if (thumbs.isNotEmpty) ...[
                  const SizedBox(height: VendoraTokens.s12),
                  Row(
                    children: [
                      for (final item in thumbs)
                        Padding(
                          padding: const EdgeInsets.only(
                            right: VendoraTokens.s8,
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(t.radiusChip),
                            child: AppImage(
                              source: item.image,
                              width: _thumbSize,
                              height: _thumbSize,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: VendoraTokens.s12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      (order.allItems.length == 1
                              ? 'orders.itemOne'
                              : 'orders.itemOther')
                          .tr(args: ['${order.allItems.length}']),
                      style: tt.bodyMedium!.copyWith(color: t.muted),
                    ),
                    PriceText(order.grandTotal, size: PriceSize.large),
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
