import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_stripe/flutter_stripe.dart'
    show FailureCode, StripeException;
import 'package:go_router/go_router.dart';
import '../../../core/models/order.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/api/app_exception.dart';
import '../../../core/services/order_service.dart';
import '../../shared/widgets/error_retry_view.dart';
import '../checkout/stripe_payment.dart';
import 'order_detail_controller.dart';
import 'orders_controller.dart';

class OrderDetailScreen extends ConsumerWidget {
  final int orderId;
  const OrderDetailScreen({super.key, required this.orderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = ref.watch(orderDetailProvider(orderId));
    return Scaffold(
      appBar: AppBar(
        title: Text('orders.detail'.tr()),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          tooltip: 'common.back'.tr(),
          onPressed: () => context.pop(),
        ),
      ),
      body: order.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorRetryView(
          error: e,
          onRetry: () => ref.invalidate(orderDetailProvider(orderId)),
        ),
        data: _buildContent,
      ),
    );
  }

  Widget _buildContent(Order order) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Order summary card
          _SectionCard(
            children: [
              _InfoRow(
                icon: Icons.tag_rounded,
                label: 'orders.orderId'.tr(),
                value: '#${order.id}',
              ),
              _InfoRow(
                icon: Icons.calendar_today_outlined,
                label: 'orders.date'.tr(),
                value: _formatDate(order.createdAt),
              ),
              _InfoRow(
                icon: Icons.info_outline_rounded,
                label: 'orders.statusLabel'.tr(),
                value: 'orders.status.${order.status.name}'.tr(),
                valueColor: _statusColor(order.status),
              ),
              _InfoRow(
                icon: Icons.payments_outlined,
                label: 'orders.total'.tr(),
                value: '₺${order.grandTotal.toStringAsFixed(2)}',
                valueStyle: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                  fontSize: 17,
                ),
              ),
            ],
          ),
          if (order.status == OrderStatus.PENDING) ...[
            const SizedBox(height: 16),
            _PayNowButton(orderId: order.id),
          ],
          const SizedBox(height: 20),

          // Items
          if (order.items.isNotEmpty) ...[
            _SectionHeader(
              icon: Icons.inventory_2_outlined,
              label: 'orders.items'.tr(),
            ),
            const SizedBox(height: 10),
            _SectionCard(
              children: order.items
                  .map(
                    (item) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.productName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w500,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '× ${item.quantity}',
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '₺${item.subtotal.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 20),
          ],

          // Sub-orders
          if (order.subOrders.isNotEmpty) ...[
            _SectionHeader(
              icon: Icons.local_shipping_outlined,
              label: 'orders.subOrders'.tr(),
            ),
            const SizedBox(height: 10),
            ...order.subOrders.map((sub) => _SubOrderCard(order: sub)),
          ],
        ],
      ),
    );
  }

  Color _statusColor(OrderStatus s) => switch (s) {
    OrderStatus.PENDING => AppColors.warning,
    OrderStatus.PAID => AppColors.primary,
    OrderStatus.DELIVERED ||
    OrderStatus.PARTIALLY_DELIVERED => AppColors.success,
    OrderStatus.CANCELLED => AppColors.error,
    _ => AppColors.textSecondary,
  };

  String _formatDate(String raw) {
    try {
      final dt = DateTime.parse(raw);
      return '${dt.day}/${dt.month}/${dt.year}';
    } catch (_) {
      return raw;
    }
  }
}

class _SubOrderCard extends StatelessWidget {
  final Order order;
  const _SubOrderCard({required this.order});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '#${order.id}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'orders.status.${order.status.name}'.tr(),
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (order.items.isNotEmpty) ...[
            const SizedBox(height: 10),
            Divider(color: Theme.of(context).dividerColor, height: 1),
            const SizedBox(height: 10),
            ...order.items.map(
              (item) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${item.productName} × ${item.quantity}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    Text(
                      '₺${item.subtotal.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String label;
  const _SectionHeader({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.textSecondary),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  final List<Widget> children;
  const _SectionCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          for (int i = 0; i < children.length; i++) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: children[i],
            ),
            if (i < children.length - 1)
              Divider(height: 1, color: Theme.of(context).dividerColor),
          ],
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;
  final TextStyle? valueStyle;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
    this.valueStyle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.textMuted),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
        ),
        Text(
          value,
          style:
              valueStyle ??
              TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: valueColor,
              ),
        ),
      ],
    );
  }
}

class _PayNowButton extends ConsumerStatefulWidget {
  const _PayNowButton({required this.orderId});
  final int orderId;

  @override
  ConsumerState<_PayNowButton> createState() => _PayNowButtonState();
}

class _PayNowButtonState extends ConsumerState<_PayNowButton> {
  bool _busy = false;

  Future<void> _pay() async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final secret = await ref
          .read(orderServiceProvider)
          .createPaymentIntent(widget.orderId);
      await ref.read(stripePaymentProvider)(secret);
      ref.invalidate(orderDetailProvider(widget.orderId));
      ref.invalidate(ordersProvider);
    } on StripeException catch (e) {
      if (e.error.code != FailureCode.Canceled) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              e.error.localizedMessage ?? 'checkout.paymentFailed'.tr(),
            ),
          ),
        );
      }
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(AppException.from(e).messageKey.tr())),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      key: const Key('order-pay-now'),
      style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
      onPressed: _busy ? null : _pay,
      child: _busy
          ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.lock_outline, size: 18),
                const SizedBox(width: 8),
                Text('orders.payNow'.tr()),
              ],
            ),
    );
  }
}
