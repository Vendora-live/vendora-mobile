import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/vendora_tokens.dart';

/// Product review sheet (task C fills the body: StarRatingInput + comment,
/// `POST /api/reviews`). Opened from product detail and order detail.
///
/// Wave 0 stub: the signature and the `sheet.productReview` key are fixed
/// (plans/phase-3.md); the task replaces only the body.
/// Returns true when something was submitted, null when dismissed.
Future<bool?> showProductReviewSheet(
  BuildContext context, {
  required int productId,
  required String productName,
}) => showModalBottomSheet<bool>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) => Padding(
    key: const Key('sheet.productReview'),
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
          'reviews.writeTitle'.tr(),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: VendoraTokens.s8),
        Text('common.comingSoon'.tr()),
      ],
    ),
  ),
);
