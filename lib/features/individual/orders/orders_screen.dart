import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/models/order.dart';
import '../../../core/theme/app_colors.dart';
import '../../shared/widgets/error_retry_view.dart';
import 'orders_controller.dart';

class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(ordersProvider);
    final controller = ref.read(ordersProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: Text('orders.title'.tr())),
      body: orders.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorRetryView(
          error: e,
          onRetry: () => ref.invalidate(ordersProvider),
        ),
        data: (state) => RefreshIndicator(
          color: AppColors.primary,
          onRefresh: controller.refresh,
          child: state.items.isEmpty
              ? _buildEmpty()
              : NotificationListener<ScrollNotification>(
                  onNotification: (n) {
                    if (n.metrics.extentAfter < 200) controller.loadMore();
                    return false;
                  },
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    itemCount: state.items.length + (state.hasMore ? 1 : 0),
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      if (i == state.items.length) {
                        return _Footer(
                          key: ValueKey(state.nextPage),
                          state: state,
                          onRetry: controller.loadMore,
                        );
                      }
                      return _OrderCard(order: state.items[i]);
                    },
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
          child: Center(child: _emptyContent()),
        ),
      ),
    );
  }

  Widget _emptyContent() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.receipt_long_rounded,
            size: 40,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Henüz Sipariş Yok',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          'orders.noOrders'.tr(),
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
        ),
      ],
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
    final onRetry = widget.onRetry;
    if (state.loadMoreError != null) {
      return Center(
        child: TextButton.icon(
          key: const Key('orders-load-more-retry'),
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: onRetry,
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: Text('common.retry'.tr()),
        ),
      );
    }
    return const Padding(
      padding: EdgeInsets.all(16),
      child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final Order order;
  const _OrderCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final status = _statusInfo(order.status);

    return GestureDetector(
      onTap: () => context.push('/individual/orders/${order.id}'),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                // Icon
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.receipt_long_rounded,
                    color: AppColors.primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                // Order id + date
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sipariş #${order.id}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _formatDate(order.createdAt),
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                // Status badge
                _StatusBadge(color: status.$1, label: status.$2.tr()),
              ],
            ),
            const SizedBox(height: 12),
            Divider(color: Theme.of(context).dividerColor, height: 1),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.inventory_2_outlined,
                      size: 14,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${order.items.length} ürün',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                Text(
                  '₺${order.grandTotal.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  (Color, String) _statusInfo(OrderStatus s) => switch (s) {
    OrderStatus.PENDING => (AppColors.warning, 'orders.status.PENDING'),
    OrderStatus.PAID => (AppColors.primary, 'orders.status.PAID'),
    OrderStatus.PARTIALLY_SHIPPED => (
      const Color(0xFF3B82F6),
      'orders.status.SHIPPED',
    ),
    OrderStatus.SHIPPED => (const Color(0xFF3B82F6), 'orders.status.SHIPPED'),
    OrderStatus.PARTIALLY_DELIVERED => (
      AppColors.success,
      'orders.status.DELIVERED',
    ),
    OrderStatus.DELIVERED => (AppColors.success, 'orders.status.DELIVERED'),
    OrderStatus.CANCELLED => (AppColors.error, 'orders.status.CANCELLED'),
    OrderStatus.PARTIALLY_REFUNDED => (
      AppColors.corpAccent,
      'orders.status.REFUNDED',
    ),
    OrderStatus.REFUNDED => (AppColors.corpAccent, 'orders.status.REFUNDED'),
  };

  String _formatDate(String raw) {
    try {
      final dt = DateTime.parse(raw);
      return '${dt.day} ${_month(dt.month)} ${dt.year}';
    } catch (_) {
      return raw;
    }
  }

  String _month(int m) => const [
    '',
    'Oca',
    'Şub',
    'Mar',
    'Nis',
    'May',
    'Haz',
    'Tem',
    'Ağu',
    'Eyl',
    'Eki',
    'Kas',
    'Ara',
  ][m];
}

class _StatusBadge extends StatelessWidget {
  final Color color;
  final String label;
  const _StatusBadge({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
