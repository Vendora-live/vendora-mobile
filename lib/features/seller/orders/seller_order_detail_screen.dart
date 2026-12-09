import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/app_exception.dart';
import '../../../core/models/order.dart';
import '../../../core/models/shipment.dart';
import '../../../core/services/seller_service.dart';
import '../../../core/theme/motion.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../individual/orders/order_date.dart';
import '../../individual/tracking/tracking_providers.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_image.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/error_retry_view.dart';
import '../../shared/widgets/price_text.dart';
import '../../shared/widgets/skeleton.dart';
import '../../shared/widgets/staggered_entrance.dart';
import '../../shared/widgets/status_badge.dart';
import '../../shared/widgets/value_switcher.dart';
import 'seller_order_format.dart';
import 'seller_orders_controller.dart';

/// One store sub-order: items, address, status. A PAID order has a single
/// action, "hand to carrier"; after that the carrier owns the status (the
/// seller can never mark an order delivered).
class SellerOrderDetailScreen extends ConsumerStatefulWidget {
  const SellerOrderDetailScreen({
    super.key,
    required this.subOrderId,
    this.initial,
  });

  final int subOrderId;
  final Order? initial;

  @override
  ConsumerState<SellerOrderDetailScreen> createState() =>
      _SellerOrderDetailScreenState();
}

class _SellerOrderDetailScreenState
    extends ConsumerState<SellerOrderDetailScreen> {
  /// Set once this screen handed the order over (the list is stale until
  /// refetched).
  Shipment? _handed;

  /// After a pull-to-refresh the provider (carrier's latest) wins over
  /// [_handed].
  bool _refreshed = false;

  Future<void> _refresh() async {
    setState(() => _refreshed = true);
    ref.invalidate(sellerOrdersProvider);
    ref.invalidate(shipmentByOrderProvider(widget.subOrderId));
    try {
      await Future.wait([
        ref.read(sellerOrdersProvider.future),
        ref.read(shipmentByOrderProvider(widget.subOrderId).future),
      ]);
    } catch (_) {
      // The card shows its own retry.
    }
  }

  Future<void> _openHandSheet(Order order) async {
    final shipment = await showModalBottomSheet<Shipment>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _HandSheet(order: order),
    );
    if (shipment == null || !mounted) return;
    setState(() => _handed = shipment);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('seller.ship.toastShipped'.tr())));
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.subOrderId;
    final title = 'seller.orders.orderNo'.tr(args: ['$id']);
    final fromList = widget.initial == null
        ? ref.watch(sellerOrdersProvider)
        : null;

    Widget body(Widget child) => Scaffold(
      appBar: AppBar(title: Text(title)),
      body: child,
    );

    if (fromList != null) {
      if (fromList.isLoading) {
        return body(
          const Padding(
            padding: EdgeInsets.all(VendoraTokens.screenPadding),
            child: Skeleton(shape: SkeletonShape.listTile),
          ),
        );
      }
      if (fromList.hasError) {
        return body(
          ErrorRetryView(
            error: fromList.error!,
            onRetry: () => ref.invalidate(sellerOrdersProvider),
          ),
        );
      }
    }
    // After a pull-to-refresh the reloaded list is fresher than `initial`.
    final refreshed = _refreshed
        ? ref
              .watch(sellerOrdersProvider)
              .valueOrNull
              ?.items
              .where((o) => o.id == id)
              .firstOrNull
        : null;
    final order =
        refreshed ??
        widget.initial ??
        fromList!.requireValue.items.where((o) => o.id == id).firstOrNull;
    if (order == null) {
      return body(
        EmptyState(
          icon: Icons.search_off_rounded,
          title: 'seller.orders.emptyAll'.tr(),
        ),
      );
    }

    // `_handed` only bridges a stale PAID order; a fresher status wins.
    final status = _handed != null && order.status == OrderStatus.PAID
        ? OrderStatus.SHIPPED
        : order.status;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: StaggerScope(
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              VendoraTokens.screenPadding,
              VendoraTokens.s8,
              VendoraTokens.screenPadding,
              VendoraTokens.s24,
            ),
            children: [
              _stagger(0, _StatusCard(order: order, status: status)),
              const SizedBox(height: VendoraTokens.s16),
              _stagger(1, _ItemsCard(order: order)),
              if (order.fullAddress?.trim().isNotEmpty ?? false) ...[
                const SizedBox(height: VendoraTokens.s16),
                _stagger(2, _AddressCard(address: order.fullAddress!.trim())),
              ],
              if (status == OrderStatus.SHIPPED ||
                  status == OrderStatus.DELIVERED) ...[
                const SizedBox(height: VendoraTokens.s16),
                _stagger(
                  3,
                  _TrackingCard(
                    order: order,
                    status: status,
                    handed: _refreshed ? null : _handed,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      bottomNavigationBar: status == OrderStatus.PAID
          ? SafeArea(
              minimum: const EdgeInsets.all(VendoraTokens.screenPadding),
              child: AppButton(
                key: const Key('seller-hand-button'),
                label: 'seller.ship.hand'.tr(),
                icon: Icons.local_shipping_outlined,
                expanded: true,
                onPressed: () => _openHandSheet(order),
              ),
            )
          : null,
    );
  }

  Widget _stagger(int index, Widget child) => staggerFirst(
    index: index,
    id: 'seller-detail-$index',
    variant: StaggerVariant.list,
    child: child,
  );
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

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

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.order, required this.status});

  final Order order;
  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'seller.common.status'.tr(),
                style: tt.titleSmall!.copyWith(color: t.fg),
              ),
              ValueSwitcher(
                valueKey: status,
                alignment: Alignment.centerRight,
                child: StatusBadge(status: status),
              ),
            ],
          ),
          const SizedBox(height: VendoraTokens.s12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'seller.orders.placed'.tr(),
                style: tt.bodyMedium!.copyWith(color: t.muted),
              ),
              Text(
                formatOrderDate(context, order.createdAt),
                style: tt.bodyMedium!.copyWith(color: t.fg),
              ),
            ],
          ),
          if (order.customerName?.trim().isNotEmpty ?? false) ...[
            const SizedBox(height: VendoraTokens.s8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'seller.common.customer'.tr(),
                  style: tt.bodyMedium!.copyWith(color: t.muted),
                ),
                Text(
                  order.customerName!.trim(),
                  style: tt.bodyMedium!.copyWith(color: t.fg),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ItemsCard extends StatelessWidget {
  const _ItemsCard({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'seller.orders.items'.tr(),
            style: tt.titleSmall!.copyWith(color: t.fg),
          ),
          const SizedBox(height: VendoraTokens.s12),
          for (final item in order.allItems)
            Padding(
              padding: const EdgeInsets.only(bottom: VendoraTokens.s12),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(t.radiusChip),
                    child: AppImage(source: item.image, width: 48, height: 48),
                  ),
                  const SizedBox(width: VendoraTokens.s12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.productName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: tt.bodyMedium!.copyWith(color: t.fg),
                        ),
                        Text(
                          'seller.orders.qty'.tr(args: ['${item.quantity}']),
                          style: tt.bodySmall!.copyWith(color: t.muted),
                        ),
                      ],
                    ),
                  ),
                  PriceText(item.subtotal),
                ],
              ),
            ),
          Divider(color: t.line, height: VendoraTokens.s16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                sellerItemCount(order.allItems.length),
                style: tt.bodyMedium!.copyWith(color: t.muted),
              ),
              PriceText(order.grandTotal, size: PriceSize.large, animate: true),
            ],
          ),
        ],
      ),
    );
  }
}

class _AddressCard extends StatelessWidget {
  const _AddressCard({required this.address});

  final String address;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'seller.orders.shipTo'.tr(),
            style: tt.titleSmall!.copyWith(color: t.fg),
          ),
          const SizedBox(height: VendoraTokens.s8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: Icon(Icons.place_outlined, color: t.softFg),
              ),
              const SizedBox(width: VendoraTokens.s8),
              Expanded(
                child: Text(
                  address,
                  style: tt.bodyMedium!.copyWith(color: t.fg, height: 1.45),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Tracking number + read-only timeline. The carrier updates it; there is no
/// action here.
class _TrackingCard extends ConsumerWidget {
  const _TrackingCard({
    required this.order,
    required this.status,
    required this.handed,
  });

  final Order order;
  final OrderStatus status;
  final Shipment? handed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final AsyncValue<Shipment?> shipment = handed != null
        ? AsyncData(handed)
        : ref.watch(shipmentByOrderProvider(order.id));

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'seller.ship.tracking'.tr(),
            style: tt.titleSmall!.copyWith(color: t.fg),
          ),
          const SizedBox(height: VendoraTokens.s8),
          shipment.when(
            loading: () =>
                const Skeleton(shape: SkeletonShape.line, height: 24),
            error: (e, _) => Row(
              children: [
                Expanded(
                  child: Text(
                    'orders.shipment.loadFailed'.tr(),
                    style: tt.bodySmall!.copyWith(color: t.muted),
                  ),
                ),
                TextButton(
                  onPressed: () =>
                      ref.invalidate(shipmentByOrderProvider(order.id)),
                  child: Text('common.retry'.tr()),
                ),
              ],
            ),
            data: (s) => s == null
                ? const SizedBox.shrink()
                : SelectableText(
                    s.trackingNumber,
                    key: const Key('seller-tracking-number'),
                    style: tt.titleMedium!.copyWith(
                      color: t.softFg,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
          ),
          const SizedBox(height: VendoraTokens.s16),
          _Timeline(
            placed: formatOrderDate(context, order.createdAt),
            shipment:
                shipment.valueOrNull?.status ?? ShipmentStatus.LABEL_CREATED,
            orderDelivered: status == OrderStatus.DELIVERED,
          ),
        ],
      ),
    );
  }
}

enum _StepState { done, now, todo }

typedef _Step = ({
  String id,
  String title,
  String subtitle,
  _StepState state,
  bool failure,
});

/// Seller view of the carrier flow: placed, handed, in transit, out for
/// delivery, delivered. A delivered order/shipment completes every step;
/// RETURNED / CANCELLED replace the remaining steps with that status.
class _Timeline extends StatelessWidget {
  const _Timeline({
    required this.placed,
    required this.shipment,
    required this.orderDelivered,
  });

  final String placed;
  final ShipmentStatus shipment;
  final bool orderDelivered;

  List<_Step> _steps() {
    final carrier = 'seller.ship.tlCarrier'.tr();
    _Step step(String id, String title, String subtitle, _StepState state) => (
      id: id,
      title: title,
      subtitle: subtitle,
      state: state,
      failure: false,
    );
    final handed = (
      'ship',
      'seller.ship.tlShip'.tr(),
      'seller.ship.carrierName'.tr(),
    );
    if (!orderDelivered && shipment.isTerminalFailure) {
      return [
        step('placed', 'seller.ship.tlPlaced'.tr(), placed, _StepState.done),
        step('ship', handed.$2, handed.$3, _StepState.done),
        (
          id: shipment.name,
          title: 'tracking.status.${shipment.name}'.tr(),
          subtitle: carrier,
          state: _StepState.now,
          failure: true,
        ),
      ];
    }
    // Position of the "now" step: 0 handed, 1 in transit, 2 out, 3 delivered.
    final current = orderDelivered
        ? 3
        : switch (shipment) {
            ShipmentStatus.IN_TRANSIT => 1,
            ShipmentStatus.OUT_FOR_DELIVERY => 2,
            ShipmentStatus.DELIVERED => 3,
            _ => 0,
          };
    final done = orderDelivered || shipment == ShipmentStatus.DELIVERED;
    _StepState at(int i) => done || i < current
        ? _StepState.done
        : i == current
        ? _StepState.now
        : _StepState.todo;
    return [
      step('placed', 'seller.ship.tlPlaced'.tr(), placed, _StepState.done),
      step(handed.$1, handed.$2, handed.$3, at(0)),
      step('transit', 'seller.ship.tlTransit'.tr(), carrier, at(1)),
      step('out', 'tracking.status.OUT_FOR_DELIVERY'.tr(), carrier, at(2)),
      step('delivered', 'seller.ship.tlDelivered'.tr(), carrier, at(3)),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final steps = _steps();
    return Semantics(
      container: true,
      label: 'seller.common.status'.tr(),
      child: Column(
        children: [
          for (var i = 0; i < steps.length; i++)
            _TimelineStep(step: steps[i], last: i == steps.length - 1),
        ],
      ),
    );
  }
}

class _TimelineStep extends StatelessWidget {
  const _TimelineStep({required this.step, required this.last});

  final _Step step;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final duration = reduceMotion(context)
        ? Duration.zero
        : VendoraTokens.durBase;
    final done = step.state == _StepState.done;
    final now = step.state == _StepState.now;
    final accent = step.failure ? t.error : t.primary;
    return IntrinsicHeight(
      key: Key('seller-step-${step.id}-${step.state.name}'),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              AnimatedContainer(
                duration: duration,
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: done
                      ? accent
                      : now
                      ? (step.failure ? accent : t.soft)
                      : t.card,
                  border: Border.all(
                    color: done || now ? accent : t.line,
                    width: 2,
                  ),
                ),
                child: ExcludeSemantics(
                  child: done
                      ? Icon(Icons.check_rounded, size: 14, color: t.onPrimary)
                      : step.failure
                      ? Icon(Icons.close_rounded, size: 14, color: t.onPrimary)
                      : now
                      ? Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: accent,
                          ),
                        )
                      : null,
                ),
              ),
              if (!last)
                Expanded(
                  child: Container(width: 2, color: done ? accent : t.line),
                ),
            ],
          ),
          const SizedBox(width: VendoraTokens.s12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: VendoraTokens.s12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    step.title,
                    style: tt.bodyMedium!.copyWith(
                      color: step.state == _StepState.todo ? t.muted : t.fg,
                      fontWeight: now ? FontWeight.w800 : FontWeight.w700,
                    ),
                  ),
                  Text(
                    step.subtitle,
                    style: tt.bodySmall!.copyWith(color: t.muted),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Confirm sheet. It runs the request itself so it stays open (and usable)
/// when the backend refuses; pops with the new [Shipment] on success.
class _HandSheet extends ConsumerStatefulWidget {
  const _HandSheet({required this.order});

  final Order order;

  @override
  ConsumerState<_HandSheet> createState() => _HandSheetState();
}

class _HandSheetState extends ConsumerState<_HandSheet> {
  bool _busy = false;
  String? _error;

  Future<void> _confirm() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final shipment = await ref
          .read(sellerServiceProvider)
          .handToCarrier(
            subOrderId: widget.order.id,
            warehouse: widget.order.storeName ?? 'Vendora',
          );
      ref.invalidate(sellerOrdersProvider);
      if (mounted) Navigator.of(context).pop(shipment);
    } catch (e) {
      if (!mounted) return;
      final text = appExceptionText(e);
      setState(() {
        _busy = false;
        _error = text;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final order = widget.order;

    Widget kv(String k, String v) => Padding(
      padding: const EdgeInsets.symmetric(vertical: VendoraTokens.s8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: tt.bodyMedium!.copyWith(color: t.muted)),
          Text(v, style: tt.bodyMedium!.copyWith(color: t.fg)),
        ],
      ),
    );

    return PopScope(
      canPop: !_busy,
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            VendoraTokens.s20,
            0,
            VendoraTokens.s20,
            VendoraTokens.s16 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'seller.ship.handTitle'.tr(),
                style: tt.titleLarge!.copyWith(color: t.fg),
              ),
              const SizedBox(height: VendoraTokens.s8),
              Text(
                'seller.ship.handBody'.tr(args: ['${order.id}']),
                style: tt.bodyMedium!.copyWith(color: t.muted),
              ),
              const SizedBox(height: VendoraTokens.s12),
              kv('seller.ship.carrier'.tr(), 'seller.ship.carrierName'.tr()),
              kv(
                'seller.orders.items'.tr(),
                sellerItemCount(order.allItems.length),
              ),
              const SizedBox(height: VendoraTokens.s8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ExcludeSemantics(
                    child: Icon(
                      Icons.info_outline_rounded,
                      size: 18,
                      color: t.softFg,
                    ),
                  ),
                  const SizedBox(width: VendoraTokens.s8),
                  Expanded(
                    child: Text(
                      'seller.ship.handNote'.tr(),
                      style: tt.bodySmall!.copyWith(color: t.muted),
                    ),
                  ),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: VendoraTokens.s12),
                Row(
                  children: [
                    ExcludeSemantics(
                      child: Icon(
                        Icons.error_outline_rounded,
                        size: 18,
                        color: t.error,
                      ),
                    ),
                    const SizedBox(width: VendoraTokens.s8),
                    Expanded(
                      child: Text(
                        _error!,
                        style: tt.bodySmall!.copyWith(color: t.error),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: VendoraTokens.s16),
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'seller.common.cancel'.tr(),
                      variant: AppButtonVariant.secondary,
                      onPressed: _busy
                          ? null
                          : () => Navigator.of(context).pop(),
                    ),
                  ),
                  const SizedBox(width: VendoraTokens.s12),
                  Expanded(
                    child: AppButton(
                      key: const Key('seller-hand-confirm'),
                      label: 'seller.common.confirm'.tr(),
                      loading: _busy,
                      onPressed: _confirm,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
