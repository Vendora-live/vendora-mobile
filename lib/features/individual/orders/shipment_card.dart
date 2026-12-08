import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/models/shipment.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../shared/widgets/skeleton.dart';
import '../tracking/tracking_providers.dart';

/// Shipment summary of one sub-order on order detail: status, tracking number
/// and ETA; tap opens the tracking timeline. "Not shipped yet" (no shipment)
/// is a calm hint, not an error.
class ShipmentCard extends ConsumerWidget {
  final int subOrderId;
  const ShipmentCard({super.key, required this.subOrderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shipment = ref.watch(shipmentByOrderProvider(subOrderId));
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;

    Widget box(Widget child) => Container(
      width: double.infinity,
      constraints: BoxConstraints(minHeight: t.minTouch),
      padding: const EdgeInsets.symmetric(
        horizontal: VendoraTokens.s12,
        vertical: VendoraTokens.s8,
      ),
      decoration: BoxDecoration(
        color: t.soft,
        borderRadius: BorderRadius.circular(t.radiusInput),
      ),
      child: child,
    );

    return shipment.when(
      loading: () => const Skeleton(shape: SkeletonShape.line, height: 48),
      error: (e, _) => box(
        Row(
          children: [
            Expanded(
              child: Text(
                'orders.shipment.loadFailed'.tr(),
                style: tt.bodySmall!.copyWith(color: t.muted),
              ),
            ),
            TextButton(
              key: Key('shipment-retry-$subOrderId'),
              style: TextButton.styleFrom(
                minimumSize: Size(t.minTouch, t.minTouch),
              ),
              onPressed: () =>
                  ref.invalidate(shipmentByOrderProvider(subOrderId)),
              child: Text('common.retry'.tr()),
            ),
          ],
        ),
      ),
      data: (s) {
        if (s == null) {
          return box(
            Row(
              children: [
                ExcludeSemantics(
                  child: Icon(Icons.inventory_2_outlined, color: t.muted),
                ),
                const SizedBox(width: VendoraTokens.s12),
                Expanded(
                  child: Text(
                    'orders.shipment.notShipped'.tr(),
                    style: tt.bodyMedium!.copyWith(color: t.muted),
                  ),
                ),
              ],
            ),
          );
        }
        final eta = s.estimatedDeliveryDate;
        final showEta =
            eta != null &&
            s.status != ShipmentStatus.DELIVERED &&
            !s.status.isTerminalFailure;
        final locale = Localizations.maybeLocaleOf(context)?.toString() ?? 'en';
        return Semantics(
          button: true,
          label:
              '${'tracking.status.${s.status.name}'.tr()}, ${s.trackingNumber}',
          excludeSemantics: true,
          child: Material(
            color: t.soft,
            borderRadius: BorderRadius.circular(t.radiusInput),
            child: InkWell(
              key: Key('shipment-card-$subOrderId'),
              borderRadius: BorderRadius.circular(t.radiusInput),
              onTap: () => context.push(
                '/individual/track/${Uri.encodeComponent(s.trackingNumber)}',
              ),
              child: Container(
                constraints: BoxConstraints(minHeight: t.minTouch),
                padding: const EdgeInsets.symmetric(
                  horizontal: VendoraTokens.s12,
                  vertical: VendoraTokens.s8,
                ),
                child: Row(
                  children: [
                    Icon(
                      s.status == ShipmentStatus.DELIVERED
                          ? Icons.inventory_rounded
                          : Icons.local_shipping_outlined,
                      color: t.softFg,
                    ),
                    const SizedBox(width: VendoraTokens.s12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'tracking.status.${s.status.name}'.tr(),
                            style: tt.titleSmall!.copyWith(color: t.fg),
                          ),
                          Text(
                            s.trackingNumber,
                            style: tt.bodySmall!.copyWith(color: t.muted),
                          ),
                          if (showEta)
                            Text(
                              '${'tracking.eta'.tr()}: '
                              '${DateFormat.MMMd(locale).format(eta)}',
                              style: tt.bodySmall!.copyWith(color: t.muted),
                            ),
                        ],
                      ),
                    ),
                    Text(
                      'orders.shipment.track'.tr(),
                      style: tt.labelLarge!.copyWith(color: t.softFg),
                    ),
                    Icon(Icons.chevron_right_rounded, color: t.softFg),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
