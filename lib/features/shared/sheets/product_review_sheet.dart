import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/app_exception.dart';
import '../../../core/services/review_service.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../providers/product_reviews_provider.dart';
import '../widgets/app_button.dart';
import '../widgets/review_form_parts.dart';
import '../widgets/star_rating.dart';

const int _maxComment = 1000;

/// Product review sheet: 1-5 stars (required) + optional comment, sent with
/// `POST /api/reviews`. Opened from product detail, the reviews screen and
/// order detail. On success it refreshes the product's reviews list and
/// returns true; dismissed -> null. The signature and the
/// `sheet.productReview` key are fixed (plans/phase-3.md).
Future<bool?> showProductReviewSheet(
  BuildContext context, {
  required int productId,
  required String productName,
}) => showModalBottomSheet<bool>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) =>
      ProductReviewSheet(productId: productId, productName: productName),
);

class ProductReviewSheet extends ConsumerStatefulWidget {
  const ProductReviewSheet({
    super.key,
    required this.productId,
    required this.productName,
  });

  final int productId;
  final String productName;

  @override
  ConsumerState<ProductReviewSheet> createState() => ProductReviewSheetState();
}

class ProductReviewSheetState extends ConsumerState<ProductReviewSheet> {
  final _comment = TextEditingController();
  int _rating = 0;
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref
          .read(reviewServiceProvider)
          .create(
            productId: widget.productId,
            starRating: _rating,
            commentText: _comment.text,
          );
      ref.invalidate(productReviewsProvider(widget.productId));
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _sending = false;
          _error = appExceptionText(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return SingleChildScrollView(
      key: const Key('sheet.productReview'),
      padding: EdgeInsets.fromLTRB(
        VendoraTokens.screenPadding,
        0,
        VendoraTokens.screenPadding,
        MediaQuery.viewInsetsOf(context).bottom +
            MediaQuery.paddingOf(context).bottom +
            VendoraTokens.s24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('reviews.writeTitle'.tr(), style: tt.titleLarge),
          const SizedBox(height: VendoraTokens.s4),
          Text(
            widget.productName,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: tt.bodyMedium!.copyWith(color: t.muted),
          ),
          const SizedBox(height: VendoraTokens.s12),
          Center(
            child: StarRatingInput(
              value: _rating,
              enabled: !_sending,
              starSize: 36,
              onChanged: (n) => setState(() => _rating = n),
            ),
          ),
          const SizedBox(height: VendoraTokens.s6),
          Center(
            child: Text(
              _rating == 0
                  ? 'reviews.tapToRate'.tr()
                  : 'reviews.ratingLabel.$_rating'.tr(),
              style: tt.labelLarge!.copyWith(
                color: _rating == 0 ? t.muted : t.fg,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: VendoraTokens.s16),
          AppTextArea(
            key: const Key('review.comment'),
            label: 'reviews.commentLabel'.tr(),
            helper: 'reviews.commentHint'.tr(),
            controller: _comment,
            maxLength: _maxComment,
            enabled: !_sending,
          ),
          const SizedBox(height: VendoraTokens.s16),
          AppButton(
            key: const Key('review.submit'),
            label: 'reviews.submit'.tr(),
            expanded: true,
            loading: _sending,
            onPressed: _rating == 0 ? null : _submit,
          ),
          if (_error != null) ...[
            const SizedBox(height: VendoraTokens.s12),
            InlineFormError(key: const Key('review.error'), message: _error!),
          ],
        ],
      ),
    );
  }
}
