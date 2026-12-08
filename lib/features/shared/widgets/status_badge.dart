import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../../core/models/order.dart';
import '../../../core/theme/vendora_tokens.dart';

/// Order status pill: colour from tokens, label from `orders.status.<NAME>`.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final pair = switch (status) {
      OrderStatus.PENDING => t.tiles[5],
      OrderStatus.PAID => TilePair(t.soft, t.softFg),
      OrderStatus.PARTIALLY_SHIPPED || OrderStatus.SHIPPED => t.tiles[4],
      OrderStatus.PARTIALLY_DELIVERED || OrderStatus.DELIVERED => t.tiles[2],
      OrderStatus.PARTIALLY_REFUNDED || OrderStatus.REFUNDED => t.tiles[1],
      OrderStatus.CANCELLED => t.tiles[3],
    };
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: VendoraTokens.s10,
        vertical: VendoraTokens.s4,
      ),
      decoration: BoxDecoration(
        color: pair.bg,
        borderRadius: BorderRadius.circular(t.radiusPill),
      ),
      child: Text(
        'orders.status.${status.name}'.tr(),
        style: Theme.of(context).textTheme.labelSmall!.copyWith(
          color: pair.fg,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
