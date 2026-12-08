import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/app_exception.dart';
import '../../../core/models/order.dart';
import '../../../core/services/refund_service.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../widgets/app_button.dart';
import '../widgets/app_image.dart';
import '../widgets/price_text.dart';

const int _maxReason = 500;
const _reasons = [
  'defective',
  'notAsDescribed',
  'wrongItem',
  'changedMind',
  'other',
];

/// Refund request sheet (`POST /api/refunds`): quick reasons + a required
/// note (≤500). Opened from order detail; the backend enforces eligibility
/// (item owner, DELIVERED, 7 days, one active request per item).
///
/// Returns true when the request was sent, null when dismissed.
Future<bool?> showRefundSheet(
  BuildContext context, {
  required OrderItem item,
}) => showModalBottomSheet<bool>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) => RefundSheetBody(item: item),
);

/// Body of [showRefundSheet]; public so goldens can render it directly.
@visibleForTesting
class RefundSheetBody extends ConsumerStatefulWidget {
  const RefundSheetBody({super.key, required this.item});
  final OrderItem item;

  @override
  ConsumerState<RefundSheetBody> createState() => _RefundSheetBodyState();
}

class _RefundSheetBodyState extends ConsumerState<RefundSheetBody> {
  final _controller = TextEditingController();
  String? _chip;
  String? _fieldError;
  String? _submitError;
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _label(String reason) => 'refunds.reasons.$reason'.tr();

  /// Puts the chosen reason in front of whatever the user already typed.
  void _pickChip(String reason) {
    var rest = _controller.text;
    if (_chip != null) {
      final prefix = '${_label(_chip!)}: ';
      if (rest.startsWith(prefix)) rest = rest.substring(prefix.length);
    }
    final text = '${_label(reason)}: $rest';
    setState(() {
      _chip = reason;
      _fieldError = null;
      _controller.value = TextEditingValue(
        text: text.length > _maxReason ? text.substring(0, _maxReason) : text,
        selection: TextSelection.collapsed(
          offset: text.length > _maxReason ? _maxReason : text.length,
        ),
      );
    });
  }

  Future<void> _submit() async {
    var reason = _controller.text.trim();
    if (reason.endsWith(':')) {
      reason = reason.substring(0, reason.length - 1).trim();
    }
    if (reason.isEmpty) {
      setState(() => _fieldError = 'refunds.reasonRequired'.tr());
      return;
    }
    setState(() {
      _busy = true;
      _fieldError = null;
      _submitError = null;
    });
    try {
      await ref
          .read(refundServiceProvider)
          .requestRefund(orderItemId: widget.item.id, reason: reason);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _submitError = appExceptionText(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final item = widget.item;
    return SingleChildScrollView(
      key: const Key('sheet.refund'),
      padding: EdgeInsets.fromLTRB(
        VendoraTokens.screenPadding,
        0,
        VendoraTokens.screenPadding,
        VendoraTokens.s24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('refunds.requestTitle'.tr(), style: tt.titleLarge),
          const SizedBox(height: VendoraTokens.s12),
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(t.radiusChip),
                child: AppImage(
                  source: item.image,
                  width: t.cartThumb,
                  height: t.cartThumb,
                ),
              ),
              const SizedBox(width: VendoraTokens.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.productName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: tt.titleSmall!.copyWith(color: t.fg),
                    ),
                    const SizedBox(height: VendoraTokens.s4),
                    Row(
                      children: [
                        Text(
                          '${'refunds.amount'.tr()} ',
                          style: tt.bodySmall!.copyWith(color: t.muted),
                        ),
                        PriceText(item.subtotal, size: PriceSize.small),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: VendoraTokens.s16),
          Text(
            'refunds.whyTitle'.tr(),
            style: tt.labelLarge!.copyWith(color: t.fg),
          ),
          const SizedBox(height: VendoraTokens.s8),
          Wrap(
            spacing: VendoraTokens.s8,
            runSpacing: VendoraTokens.s4,
            children: [
              for (final r in _reasons)
                ChoiceChip(
                  key: Key('refund-chip-$r'),
                  label: Text(_label(r)),
                  selected: _chip == r,
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  onSelected: _busy ? null : (_) => _pickChip(r),
                ),
            ],
          ),
          const SizedBox(height: VendoraTokens.s16),
          Text(
            'refunds.noteLabel'.tr(),
            style: tt.labelLarge!.copyWith(color: t.fg),
          ),
          const SizedBox(height: VendoraTokens.s6),
          TextField(
            key: const Key('refund-reason'),
            controller: _controller,
            enabled: !_busy,
            minLines: 3,
            maxLines: 5,
            maxLength: _maxReason,
            textInputAction: TextInputAction.newline,
            keyboardType: TextInputType.multiline,
            onChanged: (_) {
              if (_fieldError != null) setState(() => _fieldError = null);
            },
            decoration: InputDecoration(
              hintText: 'refunds.noteHint'.tr(),
              errorText: _fieldError,
            ),
          ),
          if (_submitError != null) ...[
            const SizedBox(height: VendoraTokens.s8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Icon(
                    Icons.error_outline_rounded,
                    size: 18,
                    color: t.error,
                  ),
                ),
                const SizedBox(width: VendoraTokens.s6),
                Expanded(
                  child: Text(
                    _submitError!,
                    style: tt.bodySmall!.copyWith(color: t.error),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: VendoraTokens.s16),
          AppButton(
            key: const Key('refund-submit'),
            label: 'refunds.submit'.tr(),
            expanded: true,
            loading: _busy,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
