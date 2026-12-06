import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../../core/models/refund.dart';
import '../../../core/theme/vendora_tokens.dart';

/// Refund request status pill: colour from tokens, label from
/// `refunds.status.<NAME>`.
class RefundStatusBadge extends StatelessWidget {
  const RefundStatusBadge({super.key, required this.status});

  final RefundStatus status;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final (pair, icon) = switch (status) {
      RefundStatus.PENDING => (t.tiles[5], Icons.schedule_rounded),
      RefundStatus.APPROVED => (t.tiles[4], Icons.check_rounded),
      RefundStatus.REFUNDED => (t.tiles[2], Icons.check_rounded),
      RefundStatus.REJECTED => (t.tiles[3], Icons.close_rounded),
      RefundStatus.FAILED => (t.tiles[3], Icons.error_outline_rounded),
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
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(child: Icon(icon, size: 14, color: pair.fg)),
          const SizedBox(width: VendoraTokens.s4),
          Text(
            'refunds.status.${status.name}'.tr(),
            style: Theme.of(context).textTheme.labelSmall!.copyWith(
              color: pair.fg,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
