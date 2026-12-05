import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../../core/models/order.dart';
import '../../../core/theme/vendora_tokens.dart';

/// Refund request sheet (task D fills the body: reasons + note,
/// `POST /api/refunds`). Opened from order detail.
///
/// Wave 0 stub: the signature and the `sheet.refund` key are fixed
/// (plans/phase-3.md); the task replaces only the body.
/// Returns true when something was submitted, null when dismissed.
Future<bool?> showRefundSheet(
  BuildContext context, {
  required OrderItem item,
}) => showModalBottomSheet<bool>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) => Padding(
    key: const Key('sheet.refund'),
    padding: const EdgeInsets.fromLTRB(
      VendoraTokens.screenPadding,
      0,
      VendoraTokens.screenPadding,
      VendoraTokens.s32,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'refunds.requestTitle'.tr(),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: VendoraTokens.s8),
        Text('common.comingSoon'.tr()),
      ],
    ),
  ),
);
