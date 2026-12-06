import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/shipment.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/error_retry_view.dart';
import '../../shared/widgets/skeleton.dart';
import 'tracking_providers.dart';

/// Normal shipment flow, in order. RETURNED / CANCELLED leave the flow and
/// are shown as a terminal step instead.
const _flow = [
  ShipmentStatus.PENDING,
  ShipmentStatus.LABEL_CREATED,
  ShipmentStatus.IN_TRANSIT,
  ShipmentStatus.OUT_FOR_DELIVERY,
  ShipmentStatus.DELIVERED,
];

enum _StepState { done, now, todo }

/// Shipment status timeline for a tracking number
/// (`/individual/track/:number`). Public: no address is shown.
class TrackingScreen extends ConsumerWidget {
  final String trackingNumber;
  const TrackingScreen({super.key, required this.trackingNumber});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shipment = ref.watch(trackingProvider(trackingNumber));
    return Scaffold(
      appBar: AppBar(title: Text('tracking.title'.tr())),
      body: shipment.when(
        loading: () => ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.all(VendoraTokens.screenPadding),
          children: const [
            Skeleton(shape: SkeletonShape.listTile),
            SizedBox(height: VendoraTokens.gridGap),
            Skeleton(shape: SkeletonShape.listTile),
            SizedBox(height: VendoraTokens.gridGap),
            Skeleton(shape: SkeletonShape.listTile),
          ],
        ),
        error: (e, _) => ErrorRetryView(
          error: e,
          onRetry: () => ref.invalidate(trackingProvider(trackingNumber)),
        ),
        data: (s) => s == null
            ? EmptyState(
                icon: Icons.search_off_rounded,
                title: 'tracking.notFound'.tr(),
                message: 'tracking.notFoundHint'.tr(),
              )
            : _Content(shipment: s),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  final Shipment shipment;
  const _Content({required this.shipment});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final locale = Localizations.maybeLocaleOf(context)?.toString() ?? 'en';
    final eta = shipment.estimatedDeliveryDate;
    return ListView(
      padding: const EdgeInsets.all(VendoraTokens.screenPadding),
      children: [
        _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'tracking.numberLabel'.tr(),
                style: tt.labelMedium!.copyWith(color: t.muted),
              ),
              const SizedBox(height: VendoraTokens.s4),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      shipment.trackingNumber,
                      style: tt.titleMedium!.copyWith(color: t.fg),
                    ),
                  ),
                  IconButton(
                    key: const Key('track-copy'),
                    tooltip: 'tracking.copy'.tr(),
                    constraints: BoxConstraints(
                      minWidth: t.minTouch,
                      minHeight: t.minTouch,
                    ),
                    icon: const Icon(Icons.copy_rounded),
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final copied = 'tracking.copied'.tr();
                      await Clipboard.setData(
                        ClipboardData(text: shipment.trackingNumber),
                      );
                      messenger.showSnackBar(SnackBar(content: Text(copied)));
                    },
                  ),
                ],
              ),
              if (eta != null) ...[
                const SizedBox(height: VendoraTokens.s8),
                _Labeled(
                  label: 'tracking.eta'.tr(),
                  value: DateFormat.MMMMEEEEd(locale).format(eta),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: VendoraTokens.gridGap),
        _Card(child: _Timeline(status: shipment.status)),
        const SizedBox(height: VendoraTokens.gridGap),
        _Card(
          child: Row(
            children: [
              Expanded(
                child: _Labeled(
                  label: 'tracking.mode'.tr(),
                  value: shipment.mode,
                ),
              ),
              Expanded(
                child: _Labeled(
                  label: 'tracking.warehouse'.tr(),
                  value: shipment.warehouse,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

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

class _Labeled extends StatelessWidget {
  final String label;
  final String value;
  const _Labeled({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: tt.labelMedium!.copyWith(color: t.muted)),
        const SizedBox(height: VendoraTokens.s4),
        Text(value, style: tt.titleSmall!.copyWith(color: t.fg)),
      ],
    );
  }
}

class _Timeline extends StatelessWidget {
  final ShipmentStatus status;
  const _Timeline({required this.status});

  @override
  Widget build(BuildContext context) {
    final steps = status.isTerminalFailure
        ? [(ShipmentStatus.PENDING, _StepState.done), (status, _StepState.now)]
        : [
            for (var i = 0; i < _flow.length; i++)
              (
                _flow[i],
                _flow.indexOf(status) > i ||
                        (status == ShipmentStatus.DELIVERED &&
                            _flow[i] == ShipmentStatus.DELIVERED)
                    ? _StepState.done
                    : _flow.indexOf(status) == i
                    ? _StepState.now
                    : _StepState.todo,
              ),
          ];
    return Column(
      children: [
        for (var i = 0; i < steps.length; i++)
          _Step(
            status: steps[i].$1,
            state: steps[i].$2,
            failure: status.isTerminalFailure && steps[i].$1 == status,
            last: i == steps.length - 1,
          ),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  final ShipmentStatus status;
  final _StepState state;
  final bool failure;
  final bool last;
  const _Step({
    required this.status,
    required this.state,
    required this.failure,
    required this.last,
  });

  static const double _dot = 24;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final accent = failure ? t.error : t.primary;
    final done = state == _StepState.done;
    final now = state == _StepState.now;
    return Semantics(
      container: true,
      label: 'tracking.status.${status.name}'.tr(),
      child: IntrinsicHeight(
        key: Key('track-step-${status.name}-${state.name}'),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: _dot,
              child: Column(
                children: [
                  Container(
                    width: _dot,
                    height: _dot,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: done
                          ? accent
                          : now
                          ? (failure ? accent : t.soft)
                          : t.card,
                      border: Border.all(
                        color: done || now ? accent : t.line,
                        width: 2,
                      ),
                    ),
                    child: done
                        ? Icon(
                            Icons.check_rounded,
                            size: 16,
                            color: t.onPrimary,
                          )
                        : failure
                        ? Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: t.onPrimary,
                          )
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
                  if (!last)
                    Expanded(
                      child: Container(width: 2, color: done ? accent : t.line),
                    ),
                ],
              ),
            ),
            const SizedBox(width: VendoraTokens.s12),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: last ? 0 : VendoraTokens.s20),
                child: Text(
                  'tracking.status.${status.name}'.tr(),
                  style: (now ? tt.titleSmall : tt.bodyMedium)!.copyWith(
                    color: state == _StepState.todo ? t.muted : t.fg,
                    fontWeight: now ? FontWeight.w800 : null,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
