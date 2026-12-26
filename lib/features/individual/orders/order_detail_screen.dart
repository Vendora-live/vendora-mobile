import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_stripe/flutter_stripe.dart'
    show FailureCode, StripeException;
import 'package:go_router/go_router.dart';
import '../../../core/models/order.dart';
import '../../../core/models/refund.dart';
import '../../../core/api/app_exception.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../shared/providers/my_reviews_provider.dart';
import '../../shared/sheets/product_review_sheet.dart';
import '../../shared/sheets/refund_sheet.dart';
import '../../shared/sheets/store_review_sheet.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_image.dart';
import '../../shared/widgets/bottom_action_bar.dart';
import '../../shared/widgets/error_retry_view.dart';
import '../../shared/notifications/push_provider.dart';
import '../../shared/widgets/payment_success.dart';
import '../../shared/widgets/price_text.dart';
import '../../shared/widgets/reviewed_label.dart';
import '../../shared/widgets/skeleton.dart';
import '../../shared/widgets/status_badge.dart';
import '../checkout/pay_order.dart';
import '../checkout/payment_method_picker.dart';
import '../refunds/refund_status_badge.dart';
import '../refunds/refunds_controller.dart';
import 'order_date.dart';
import 'order_detail_controller.dart';
import 'orders_controller.dart';
import 'shipment_card.dart';

class OrderDetailScreen extends ConsumerWidget {
  final int orderId;

  /// Opens the review form of the first delivered product without a review
  /// ("Review" in the notifications).
  final bool openReview;
  const OrderDetailScreen({
    super.key,
    required this.orderId,
    this.openReview = false,
  });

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
          data: (o) => openReview
              ? _ReviewOnOpen(
                  order: o,
                  child: _Content(order: o),
                )
              : _Content(order: o),
        ),
        bottomNavigationBar: switch (order.valueOrNull) {
          final o? when o.status == OrderStatus.PENDING => _PayBar(order: o),
          _ => null,
        },
      ),
    );
  }
}

class _ReviewOnOpen extends ConsumerStatefulWidget {
  final Order order;
  final Widget child;
  const _ReviewOnOpen({required this.order, required this.child});

  @override
  ConsumerState<_ReviewOnOpen> createState() => _ReviewOnOpenState();
}

class _ReviewOnOpenState extends ConsumerState<_ReviewOnOpen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _open());
  }

  Future<void> _open() async {
    final items = [
      for (final sub in widget.order.subOrders)
        if (sub.status == OrderStatus.DELIVERED) ...sub.items,
    ];
    if (!mounted || items.isEmpty) return;
    final Set<int> reviewed;
    try {
      reviewed = await ref.read(reviewedProductIdsProvider.future);
    } catch (_) {
      return; // the buttons on the page are still there
    }
    final item = items
        .where((i) => !reviewed.contains(i.productId))
        .firstOrNull;
    if (mounted && item != null) await _reviewProduct(context, ref, item);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

Future<void> _reviewProduct(
  BuildContext context,
  WidgetRef ref,
  OrderItem item,
) async {
  final done = await showProductReviewSheet(
    context,
    productId: item.productId,
    productName: item.productName,
  );
  if (done == true) ref.invalidate(reviewedProductIdsProvider);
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

  /// Optional per-item action row (review / refund) under the item.
  final Widget? Function(OrderItem item)? actionsFor;
  const _ItemList({required this.items, this.actionsFor});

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
          InkWell(
            key: Key('order-item-${items[i].id}'),
            onTap: () =>
                context.push('/individual/products/${items[i].productId}'),
            borderRadius: BorderRadius.circular(t.radiusChip),
            child: Row(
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
          ),
          if (actionsFor?.call(items[i]) case final actions?) ...[
            const SizedBox(height: VendoraTokens.s8),
            actions,
          ],
        ],
      ],
    );
  }
}

class _SubOrderCard extends ConsumerWidget {
  final Order order;
  const _SubOrderCard({required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final delivered = order.status == OrderStatus.DELIVERED;
    final shipped =
        order.status != OrderStatus.PENDING &&
        order.status != OrderStatus.CANCELLED;
    // Only delivered sub-orders need the user's refund requests.
    final refunds = delivered
        ? (ref.watch(refundByItemProvider).valueOrNull ?? const {})
        : const <int, RefundRequest>{};
    final daysLeft = order.refundDaysLeft(DateTime.now());
    final storeId = order.storeId;
    final storeName = order.storeName;

    return Padding(
      padding: const EdgeInsets.only(bottom: VendoraTokens.gridGap),
      child: _Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (storeName != null && storeName.isNotEmpty)
                        Text(
                          storeName,
                          style: tt.titleSmall!.copyWith(color: t.fg),
                        ),
                      Text(
                        'orders.subOrderNumber'.tr(args: ['${order.id}']),
                        style:
                            (storeName == null || storeName.isEmpty
                                    ? tt.titleSmall
                                    : tt.bodySmall)!
                                .copyWith(
                                  color: storeName == null || storeName.isEmpty
                                      ? t.fg
                                      : t.muted,
                                ),
                      ),
                    ],
                  ),
                ),
                StatusBadge(status: order.status),
              ],
            ),
            if (shipped) ...[
              const SizedBox(height: VendoraTokens.s12),
              ShipmentCard(subOrderId: order.id),
            ],
            if (order.items.isNotEmpty) ...[
              const SizedBox(height: VendoraTokens.s12),
              _ItemList(
                items: order.items,
                actionsFor: delivered
                    ? (item) => _ItemActions(
                        item: item,
                        refund: refunds[item.id],
                        canRefund: daysLeft != null,
                      )
                    : null,
              ),
            ],
            if (delivered && daysLeft != null) ...[
              const SizedBox(height: VendoraTokens.s12),
              Row(
                key: Key('refund-window-${order.id}'),
                children: [
                  ExcludeSemantics(
                    child: Icon(
                      Icons.event_available_outlined,
                      size: 18,
                      color: t.muted,
                    ),
                  ),
                  const SizedBox(width: VendoraTokens.s6),
                  Expanded(
                    child: Text(
                      'orders.refundDaysLeft'.tr(args: ['$daysLeft']),
                      style: tt.bodySmall!.copyWith(color: t.muted),
                    ),
                  ),
                ],
              ),
            ],
            if (delivered && storeId != null && storeId != 0) ...[
              const SizedBox(height: VendoraTokens.s12),
              if (ref
                      .watch(reviewedStoreIdsProvider)
                      .valueOrNull
                      ?.contains(storeId) ??
                  false)
                ReviewedLabel(
                  key: Key('store-rated-${order.id}'),
                  label: 'orders.storeRated'.tr(),
                )
              else
                AppButton(
                  key: Key('rate-store-${order.id}'),
                  label: 'orders.rateStore'.tr(),
                  icon: Icons.storefront_outlined,
                  variant: AppButtonVariant.secondary,
                  expanded: true,
                  onPressed: () async {
                    final done = await showStoreReviewSheet(
                      context,
                      storeId: storeId,
                      storeName: storeName ?? '',
                    );
                    if (done == true) ref.invalidate(reviewedStoreIdsProvider);
                  },
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Review + refund actions under one item of a delivered sub-order.
class _ItemActions extends ConsumerWidget {
  final OrderItem item;
  final RefundRequest? refund;
  final bool canRefund;
  const _ItemActions({
    required this.item,
    required this.refund,
    required this.canRefund,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final request = refund;
    final reviewed =
        ref
            .watch(reviewedProductIdsProvider)
            .valueOrNull
            ?.contains(item.productId) ??
        false;
    return Row(
      children: [
        Expanded(
          child: reviewed
              ? ReviewedLabel(
                  key: Key('reviewed-${item.id}'),
                  label: 'orders.reviewed'.tr(),
                )
              : AppButton(
                  key: Key('review-button-${item.id}'),
                  label: 'orders.rateProduct'.tr(),
                  icon: Icons.star_outline_rounded,
                  variant: AppButtonVariant.secondary,
                  expanded: true,
                  onPressed: () => _reviewProduct(context, ref, item),
                ),
        ),
        if (request != null || canRefund) ...[
          const SizedBox(width: VendoraTokens.s8),
          Expanded(
            child: request != null
                ? FittedBox(
                    fit: BoxFit.scaleDown,
                    child: RefundStatusBadge(status: request.status),
                  )
                : AppButton(
                    key: Key('refund-button-${item.id}'),
                    label: 'orders.requestRefund'.tr(),
                    variant: AppButtonVariant.text,
                    expanded: true,
                    onPressed: () async {
                      final sent = await showRefundSheet(context, item: item);
                      if (sent == true) {
                        ref.invalidate(refundByItemProvider);
                        ref.invalidate(myRefundsProvider);
                      }
                    },
                  ),
          ),
        ],
      ],
    );
  }
}

/// Floating "Pay now" bar for PENDING orders; asks for the method when
/// there is a choice.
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
      final methods = await ref.read(paymentMethodsProvider.future);
      if (!mounted) return;
      final method = await choosePaymentMethod(context, methods);
      if (method == null || !mounted) return;
      final paid = await payOrder(context, ref, widget.order.id, method);
      if (paid && mounted) {
        await showPaymentSuccess(context);
        if (mounted) await ref.read(pushProvider.notifier).askAfterOrder();
      }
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
      messenger.showSnackBar(SnackBar(content: Text(appExceptionText(e))));
      // e.g. PAYMENT_ALREADY_COMPLETED: the backend may have just marked it
      // paid (lost webhook), so show the current status.
      ref.invalidate(orderDetailProvider(widget.order.id));
      ref.invalidate(ordersProvider);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(paymentMethodsProvider); // loaded before the tap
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
