import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/vendora_tokens.dart';

/// Store review sheet (task B fills the body: three StarRatingInputs +
/// comment, `POST /api/store-reviews`). Opened from store detail and order detail.
///
/// Wave 0 stub: the signature and the `sheet.storeReview` key are fixed
/// (plans/phase-3.md); the task replaces only the body.
/// Returns true when something was submitted, null when dismissed.
Future<bool?> showStoreReviewSheet(
  BuildContext context, {
  required int storeId,
  required String storeName,
}) => showModalBottomSheet<bool>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) => Padding(
    key: const Key('sheet.storeReview'),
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
          'stores.writeReviewTitle'.tr(),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: VendoraTokens.s8),
        Text('common.comingSoon'.tr()),
      ],
    ),
  ),
);
