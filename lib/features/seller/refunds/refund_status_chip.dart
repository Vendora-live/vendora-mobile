import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../../core/models/refund.dart';
import '../../../core/theme/vendora_tokens.dart';

/// Refund status pill (icon + label).
class RefundStatusChip extends StatelessWidget {
  const RefundStatusChip({super.key, required this.status});

  final RefundStatus status;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final (pair, icon, key) = switch (status) {
      RefundStatus.PENDING => (
        t.tiles[5],
        Icons.schedule_rounded,
        'chipPending',
      ),
      RefundStatus.APPROVED => (t.tiles[2], Icons.check_rounded, 'approved'),
      RefundStatus.REFUNDED => (t.tiles[2], Icons.check_rounded, 'refunded'),
      RefundStatus.REJECTED => (t.tiles[3], Icons.close_rounded, 'rejected'),
      RefundStatus.FAILED => (
        t.tiles[3],
        Icons.error_outline_rounded,
        'failed',
      ),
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
            'seller.refunds.$key'.tr(),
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
