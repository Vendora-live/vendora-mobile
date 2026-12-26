import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/app_exception.dart';
import '../../../core/models/refund.dart';
import '../../../core/services/seller_service.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/price_text.dart';
import '../common/seller_meta.dart';
import 'refund_status_chip.dart';
import 'sheet_parts.dart';

const int _maxReason = 500;

enum RefundDecision { approve, reject }

/// Read-only details of [refund]. For a pending request it offers Approve and
/// Reject, for a failed one only sending it again (Approve), and returns the chosen [RefundDecision] (the caller opens the
/// matching confirm sheet); otherwise null.
Future<RefundDecision?> showRefundDetailSheet(
  BuildContext context, {
  required RefundRequest refund,
}) => showModalBottomSheet<RefundDecision>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) => _RefundDetailBody(refund: refund),
);

/// Confirm sheet; calls `approveRefund`. True when the refund was approved.
Future<bool?> showApproveRefundSheet(
  BuildContext context, {
  required RefundRequest refund,
}) => showModalBottomSheet<bool>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) => _ApproveBody(refund: refund),
);

/// Reject sheet with a required reason; calls `rejectRefund`. True on success.
Future<bool?> showRejectRefundSheet(
  BuildContext context, {
  required RefundRequest refund,
}) => showModalBottomSheet<bool>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) => _RejectBody(refund: refund),
);

class _RefundDetailBody extends StatelessWidget {
  const _RefundDetailBody({required this.refund});

  final RefundRequest refund;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final rejection = refund.rejectionReason;
    final pending = refund.status == RefundStatus.PENDING;
    final failed = refund.status == RefundStatus.FAILED;
    return SellerSheetFrame(
      key: const Key('sheet.refundDetail'),
      children: [
        Row(
          children: [
            Expanded(
              child: Text('seller.refunds.title'.tr(), style: tt.titleLarge),
            ),
            RefundStatusChip(status: refund.status),
          ],
        ),
        const SizedBox(height: VendoraTokens.s12),
        if (refund.customerName?.trim().isNotEmpty ?? false)
          _Kv(
            label: 'seller.common.customer'.tr(),
            value: Text(refund.customerName!.trim(), style: _valueStyle(tt, t)),
          ),
        if (refund.createdAt != null)
          _Kv(
            label: 'seller.common.date'.tr(),
            value: Text(
              sellerDate(context, refund.createdAt!),
              style: _valueStyle(tt, t),
            ),
          ),
        _Kv(
          label: 'seller.common.product'.tr(),
          value: Text(refund.productName, style: _valueStyle(tt, t)),
        ),
        _Kv(
          label: 'seller.common.amount'.tr(),
          value: PriceText(refund.refundAmount),
        ),
        if (refund.reason.isNotEmpty)
          _Kv(
            label: 'seller.common.reason'.tr(),
            value: Text(refund.reason, style: _valueStyle(tt, t)),
          ),
        if (rejection != null && rejection.isNotEmpty)
          _Kv(
            label: 'seller.refunds.rejectLabel'.tr(),
            value: Text(rejection, style: _valueStyle(tt, t)),
          ),
        if (failed || refund.status == RefundStatus.APPROVED) ...[
          const SizedBox(height: VendoraTokens.s8),
          Text(
            (failed ? 'seller.refunds.failedNote' : 'seller.refunds.onItsWay')
                .tr(),
            style: tt.bodyMedium!.copyWith(color: t.muted),
          ),
        ],
        if (pending || failed) ...[
          const SizedBox(height: VendoraTokens.s16),
          Row(
            children: [
              if (pending) ...[
                Expanded(
                  child: AppButton(
                    key: const Key('refund-detail-reject'),
                    label: 'seller.refunds.reject'.tr(),
                    variant: AppButtonVariant.secondary,
                    expanded: true,
                    onPressed: () =>
                        Navigator.of(context).pop(RefundDecision.reject),
                  ),
                ),
                const SizedBox(width: VendoraTokens.s12),
              ],
              Expanded(
                child: AppButton(
                  key: const Key('refund-detail-approve'),
                  label:
                      (failed
                              ? 'seller.refunds.retry'
                              : 'seller.refunds.approve')
                          .tr(),
                  expanded: true,
                  onPressed: () =>
                      Navigator.of(context).pop(RefundDecision.approve),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  TextStyle _valueStyle(TextTheme tt, VendoraTokens t) =>
      tt.bodyMedium!.copyWith(color: t.fg, fontWeight: FontWeight.w700);
}

class _Kv extends StatelessWidget {
  const _Kv({required this.label, required this.value});

  final String label;
  final Widget value;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: VendoraTokens.s6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium!.copyWith(color: t.muted),
            ),
          ),
          Expanded(
            child: Align(alignment: Alignment.centerLeft, child: value),
          ),
        ],
      ),
    );
  }
}

/// Runs [action]; on success pops true, on failure shows the error inline and
/// as a snackbar and keeps the sheet open.
mixin _SubmitState<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  bool busy = false;
  String? submitError;

  int get storeId => ref.read(authProvider)!.storeId!;

  Future<void> submit(Future<void> Function() action) async {
    if (busy) return;
    setState(() {
      busy = true;
      submitError = null;
    });
    try {
      await action();
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      final message = appExceptionText(e);
      setState(() {
        busy = false;
        submitError = message;
      });
      showSellerSnack(context, message);
    }
  }
}

class _ApproveBody extends ConsumerStatefulWidget {
  const _ApproveBody({required this.refund});

  final RefundRequest refund;

  @override
  ConsumerState<_ApproveBody> createState() => _ApproveBodyState();
}

class _ApproveBodyState extends ConsumerState<_ApproveBody>
    with _SubmitState<_ApproveBody> {
  String _money(BuildContext context) {
    final locale = Localizations.maybeLocaleOf(context)?.toString() ?? 'en';
    return NumberFormat.currency(
      locale: locale,
      symbol: '₺',
      decimalDigits: 2,
    ).format(widget.refund.refundAmount);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return SellerSheetFrame(
      key: const Key('sheet.refundApprove'),
      children: [
        Text('seller.refunds.approveTitle'.tr(), style: tt.titleLarge),
        const SizedBox(height: VendoraTokens.s8),
        Text(
          'seller.refunds.approveBody'.tr(args: [_money(context)]),
          style: tt.bodyMedium!.copyWith(color: t.muted),
        ),
        if (submitError != null) ...[
          const SizedBox(height: VendoraTokens.s12),
          SheetErrorRow(message: submitError!),
        ],
        const SizedBox(height: VendoraTokens.s16),
        Row(
          children: [
            Expanded(
              child: AppButton(
                label: 'seller.common.cancel'.tr(),
                variant: AppButtonVariant.secondary,
                expanded: true,
                onPressed: busy ? null : () => Navigator.of(context).pop(),
              ),
            ),
            const SizedBox(width: VendoraTokens.s12),
            Expanded(
              child: AppButton(
                key: const Key('refund-approve-confirm'),
                label: 'seller.refunds.approve'.tr(),
                expanded: true,
                loading: busy,
                onPressed: () => submit(
                  () => ref
                      .read(sellerServiceProvider)
                      .approveRefund(
                        refundId: widget.refund.id,
                        storeId: storeId,
                      ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _RejectBody extends ConsumerStatefulWidget {
  const _RejectBody({required this.refund});

  final RefundRequest refund;

  @override
  ConsumerState<_RejectBody> createState() => _RejectBodyState();
}

class _RejectBodyState extends ConsumerState<_RejectBody>
    with _SubmitState<_RejectBody> {
  final _controller = TextEditingController();
  String? _fieldError;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _reject() async {
    final reason = _controller.text.trim();
    if (reason.isEmpty) {
      setState(() => _fieldError = 'seller.refunds.rejectError'.tr());
      return;
    }
    await submit(
      () => ref
          .read(sellerServiceProvider)
          .rejectRefund(
            refundId: widget.refund.id,
            storeId: storeId,
            reason: reason,
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return SellerSheetFrame(
      key: const Key('sheet.refundReject'),
      children: [
        Text('seller.refunds.rejectTitle'.tr(), style: tt.titleLarge),
        const SizedBox(height: VendoraTokens.s8),
        Text(
          'seller.refunds.rejectBody'.tr(),
          style: tt.bodyMedium!.copyWith(color: t.muted),
        ),
        const SizedBox(height: VendoraTokens.s16),
        Text(
          'seller.refunds.rejectLabel'.tr(),
          style: tt.labelLarge!.copyWith(color: t.fg),
        ),
        const SizedBox(height: VendoraTokens.s6),
        TextField(
          key: const Key('refund-reject-reason'),
          controller: _controller,
          enabled: !busy,
          minLines: 3,
          maxLines: 5,
          maxLength: _maxReason,
          keyboardType: TextInputType.multiline,
          textInputAction: TextInputAction.newline,
          onChanged: (_) {
            if (_fieldError != null) setState(() => _fieldError = null);
          },
          decoration: InputDecoration(errorText: _fieldError),
        ),
        if (submitError != null) ...[
          const SizedBox(height: VendoraTokens.s8),
          SheetErrorRow(message: submitError!),
        ],
        const SizedBox(height: VendoraTokens.s16),
        Row(
          children: [
            Expanded(
              child: AppButton(
                label: 'seller.common.cancel'.tr(),
                variant: AppButtonVariant.secondary,
                expanded: true,
                onPressed: busy ? null : () => Navigator.of(context).pop(),
              ),
            ),
            const SizedBox(width: VendoraTokens.s12),
            Expanded(
              child: AppButton(
                key: const Key('refund-reject-confirm'),
                label: 'seller.refunds.reject'.tr(),
                variant: AppButtonVariant.destructive,
                expanded: true,
                loading: busy,
                onPressed: _reject,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
