import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_stripe/flutter_stripe.dart'
    show FailureCode, StripeException;
import 'package:go_router/go_router.dart';
import '../../../core/models/order.dart';
import '../../../core/api/app_exception.dart';
import '../../../core/services/order_service.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../shared/widgets/app_image.dart';
import '../../shared/widgets/bottom_action_bar.dart';
import '../../shared/widgets/error_retry_view.dart';
import '../../shared/widgets/payment_success.dart';
import '../../shared/widgets/price_text.dart';
import '../../shared/widgets/skeleton.dart';
import '../../shared/widgets/status_badge.dart';
import '../checkout/stripe_payment.dart';
import 'order_date.dart';
import 'order_detail_controller.dart';
import 'orders_controller.dart';

class OrderDetailScreen extends ConsumerWidget {
  final int orderId;
  const OrderDetailScreen({super.key, required this.orderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = ref.watch(orderDetailProvider(orderId));
    // Opened with `go` (e.g. after a cancelled payment) there is nothing to
    // pop; back then goes to the orders list instead of leaving the app.
    final router = GoRouter.maybeOf(context);
    final canPop = router?.canPop() ?? Navigator.of(context).canPop();
    void back() =>
        canPop ? Navigator.of(context).pop() : router?.go('/individual/orders');
    return PopScope(
      canPop: canPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) back();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text('orders.detail'.tr()),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
            tooltip: 'common.back'.tr(),
            onPressed: back,
          ),
        ),
        body: order.when(
          loading: () => const _DetailSkeleton(),
          error: (e, _) => ErrorRetryView(
            error: e,
            onRetry: () => ref.invalidate(orderDetailProvider(orderId)),
          ),
          data: (o) => _Content(order: o),
        ),
        bottomNavigationBar: switch (order.valueOrNull) {
          final o? when o.status == OrderStatus.PENDING => _PayBar(order: o),
          _ => null,
        },
      ),
    );
  }
}

class _DetailSkeleton extends StatelessWidget {
  const _DetailSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(VendoraTokens.screenPadding),
      children: const [
        Skeleton(shape: SkeletonShape.listTile),
        SizedBox(height: VendoraTokens.s16),
        Skeleton(shape: SkeletonShape.listTile),
        SizedBox(height: VendoraTokens.gridGap),
        Skeleton(shape: SkeletonShape.listTile),
      ],
    );
  }
}

class _Content extends StatelessWidget {
  final Order order;
  const _Content({required this.order});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(VendoraTokens.screenPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Card(
            key: Key('order-header-${order.id}'),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'orders.orderNumber'.tr(args: ['${order.id}']),
                        style: tt.titleMedium!.copyWith(color: t.fg),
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
          ),
          if (order.items.isNotEmpty) ...[
            const SizedBox(height: VendoraTokens.s20),
            _SectionTitle('orders.items'.tr()),
            _Card(child: _ItemList(items: order.items)),
          ],
          if (order.subOrders.isNotEmpty) ...[
            const SizedBox(height: VendoraTokens.s20),
            _SectionTitle('orders.subOrders'.tr()),
            for (final sub in order.subOrders) _SubOrderCard(order: sub),
          ],
          const SizedBox(height: VendoraTokens.s20),
          _Card(
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'orders.total'.tr(),
                    style: tt.titleSmall!.copyWith(color: t.muted),
                  ),
                ),
                PriceText(order.grandTotal, size: PriceSize.large),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: VendoraTokens.s10),
    child: Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.titleMedium!.copyWith(color: context.tokens.fg),
    ),
  );
}

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(VendoraTokens.s16),
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(t.radiusCard),
        boxShadow: t.cardShadow,
      ),
      child: child,
    );
  }
}

class _ItemList extends StatelessWidget {
  final List<OrderItem> items;
  const _ItemList({required this.items});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return Column(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: VendoraTokens.s10),
              child: Divider(height: 1, color: t.line),
            ),
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(t.radiusChip),
                child: AppImage(
                  source: items[i].image,
                  width: t.cartThumb,
                  height: t.cartThumb,
                ),
              ),
              const SizedBox(width: VendoraTokens.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      items[i].productName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: tt.titleSmall!.copyWith(color: t.fg),
                    ),
                    const SizedBox(height: VendoraTokens.s4),
                    Row(
                      children: [
                        Text(
                          '${items[i].quantity} ×',
                          style: tt.bodySmall!.copyWith(color: t.muted),
                        ),
                        const SizedBox(width: VendoraTokens.s4),
                        PriceText(items[i].price, size: PriceSize.small),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: VendoraTokens.s8),
              PriceText(items[i].subtotal),
            ],
          ),
        ],
      ],
    );
  }
}

class _SubOrderCard extends StatelessWidget {
  final Order order;
  const _SubOrderCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: VendoraTokens.gridGap),
      child: _Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'orders.subOrderNumber'.tr(args: ['${order.id}']),
                    style: tt.titleSmall!.copyWith(color: t.fg),
                  ),
                ),
                StatusBadge(status: order.status),
              ],
            ),
            if (order.items.isNotEmpty) ...[
              const SizedBox(height: VendoraTokens.s12),
              _ItemList(items: order.items),
            ],
          ],
        ),
      ),
    );
  }
}

/// Floating "Pay now" bar for PENDING orders (existing PaymentSheet flow).
class _PayBar extends ConsumerStatefulWidget {
  const _PayBar({required this.order});
  final Order order;

  @override
  ConsumerState<_PayBar> createState() => _PayBarState();
}

class _PayBarState extends ConsumerState<_PayBar> {
  bool _busy = false;

  Future<void> _pay() async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final secret = await ref
          .read(orderServiceProvider)
          .createPaymentIntent(widget.order.id);
      await ref.read(stripePaymentProvider)(secret);
      if (mounted) await showPaymentSuccess(context);
      ref.invalidate(orderDetailProvider(widget.order.id));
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
    return BottomActionBar(
      key: const Key('order-pay-now'),
      label: 'orders.total'.tr(),
      price: widget.order.grandTotal,
      ctaLabel: 'orders.payNow'.tr(),
      loading: _busy,
      onCta: _busy ? null : _pay,
    );
  }
}
