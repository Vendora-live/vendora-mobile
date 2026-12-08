import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/app_exception.dart';
import '../../../core/services/store_service.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../widgets/app_button.dart';
import '../widgets/star_rating.dart';

/// Store review sheet: three star inputs (delivery, communication, packaging)
/// + an optional comment, `POST /api/store-reviews`. Opened from store detail
/// and order detail. Returns true when the review was submitted, null when
/// dismissed.
Future<bool?> showStoreReviewSheet(
  BuildContext context, {
  required int storeId,
  required String storeName,
}) => showModalBottomSheet<bool>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) => StoreReviewForm(storeId: storeId, storeName: storeName),
);

/// Sheet content; public so goldens can render it without a route.
class StoreReviewForm extends ConsumerStatefulWidget {
  const StoreReviewForm({
    super.key,
    required this.storeId,
    required this.storeName,
  });

  final int storeId;
  final String storeName;

  @override
  ConsumerState<StoreReviewForm> createState() => StoreReviewFormState();
}

class StoreReviewFormState extends ConsumerState<StoreReviewForm> {
  final _comment = TextEditingController();
  int _delivery = 0;
  int _communication = 0;
  int _packaging = 0;
  bool _sending = false;
  String? _error;

  bool get _complete => _delivery > 0 && _communication > 0 && _packaging > 0;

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
          .read(storeServiceProvider)
          .createReview(
            storeId: widget.storeId,
            deliveryRating: _delivery,
            communicationRating: _communication,
            packagingRating: _packaging,
            commentText: _comment.text,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('stores.reviewThanks'.tr())));
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = appExceptionText(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return SingleChildScrollView(
      key: const Key('sheet.storeReview'),
      padding: EdgeInsets.fromLTRB(
        VendoraTokens.screenPadding,
        0,
        VendoraTokens.screenPadding,
        MediaQuery.of(context).viewInsets.bottom + VendoraTokens.s24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              'stores.reviewSheetTitle'.tr(
                namedArgs: {'name': widget.storeName},
              ),
              style: tt.titleLarge!.copyWith(color: t.fg),
            ),
          ),
          const SizedBox(height: VendoraTokens.s4),
          Text(
            'stores.reviewSheetHint'.tr(),
            style: tt.bodySmall!.copyWith(color: t.muted),
          ),
          const SizedBox(height: VendoraTokens.s12),
          _RatingRow(
            key: const Key('storeReview.delivery'),
            label: 'stores.delivery'.tr(),
            value: _delivery,
            enabled: !_sending,
            onChanged: (n) => setState(() => _delivery = n),
          ),
          _RatingRow(
            key: const Key('storeReview.communication'),
            label: 'stores.communication'.tr(),
            value: _communication,
            enabled: !_sending,
            onChanged: (n) => setState(() => _communication = n),
          ),
          _RatingRow(
            key: const Key('storeReview.packaging'),
            label: 'stores.packaging'.tr(),
            value: _packaging,
            enabled: !_sending,
            onChanged: (n) => setState(() => _packaging = n),
          ),
          const SizedBox(height: VendoraTokens.s12),
          Text(
            'stores.commentLabel'.tr(),
            style: tt.labelLarge!.copyWith(color: t.fg),
          ),
          const SizedBox(height: VendoraTokens.s6),
          TextField(
            key: const Key('storeReview.comment'),
            controller: _comment,
            enabled: !_sending,
            minLines: 3,
            maxLines: 5,
            textInputAction: TextInputAction.newline,
            decoration: InputDecoration(hintText: 'stores.commentHint'.tr()),
          ),
          if (_error != null) ...[
            const SizedBox(height: VendoraTokens.s12),
            Semantics(
              liveRegion: true,
              child: Text(
                _error!,
                key: const Key('storeReview.error'),
                style: tt.bodySmall!.copyWith(color: t.error),
              ),
            ),
          ],
          const SizedBox(height: VendoraTokens.s16),
          AppButton(
            key: const Key('storeReview.submit'),
            label: 'stores.submitReview'.tr(),
            expanded: true,
            loading: _sending,
            onPressed: _complete ? _submit : null,
          ),
          if (!_complete) ...[
            const SizedBox(height: VendoraTokens.s6),
            Center(
              child: Text(
                'stores.rateAllHint'.tr(),
                style: tt.bodySmall!.copyWith(color: t.muted),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RatingRow extends StatelessWidget {
  const _RatingRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    required this.enabled,
  });

  final String label;
  final int value;
  final ValueChanged<int> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: VendoraTokens.s8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(label, style: tt.labelLarge!.copyWith(color: t.fg)),
              const Spacer(),
              if (value > 0)
                Text(
                  'stores.ratingWord.$value'.tr(),
                  style: tt.labelMedium!.copyWith(color: t.muted),
                ),
            ],
          ),
          StarRatingInput(value: value, onChanged: onChanged, enabled: enabled),
        ],
      ),
    );
  }
}
