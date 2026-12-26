import 'dart:async';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../shared/widgets/app_button.dart';

const _checkEvery = Duration(seconds: 3);

/// Shown under the payment page. Asks the backend until the order is paid:
/// neither platform tells reliably when the browser tab closes, and the
/// address the page ends on is no proof. False when the buyer leaves.
Future<bool> showPaymentWaitSheet(
  BuildContext context, {
  required Future<bool> Function() isPaid,
  required VoidCallback reopen,
}) async =>
    await showModalBottomSheet<bool>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      isScrollControlled: true,
      builder: (_) => _PaymentWaitBody(isPaid: isPaid, reopen: reopen),
    ) ??
    false;

class _PaymentWaitBody extends StatefulWidget {
  const _PaymentWaitBody({required this.isPaid, required this.reopen});

  final Future<bool> Function() isPaid;
  final VoidCallback reopen;

  @override
  State<_PaymentWaitBody> createState() => _PaymentWaitBodyState();
}

class _PaymentWaitBodyState extends State<_PaymentWaitBody> {
  late final Timer _timer = Timer.periodic(_checkEvery, (_) => _check());
  bool _checking = false;
  bool _left = false;

  @override
  void initState() {
    super.initState();
    _timer; // starts it
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  Future<void> _check() async {
    if (_checking || _left) return;
    _checking = true;
    try {
      if (await widget.isPaid()) _leave(paid: true);
    } catch (_) {
      // No connection for a moment: the next check asks again.
    } finally {
      _checking = false;
    }
  }

  void _leave({required bool paid}) {
    if (_left || !mounted) return;
    _left = true;
    Navigator.of(context).pop(paid);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return SafeArea(
      key: const Key('sheet.paymentWait'),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(VendoraTokens.screenPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('payment.waitTitle'.tr(), style: tt.titleLarge),
            const SizedBox(height: VendoraTokens.s8),
            Text(
              'payment.waitBody'.tr(),
              style: tt.bodyMedium!.copyWith(color: t.muted),
            ),
            const SizedBox(height: VendoraTokens.s24),
            AppButton(
              key: const Key('payment-wait-reopen'),
              label: 'payment.reopen'.tr(),
              expanded: true,
              onPressed: widget.reopen,
            ),
            const SizedBox(height: VendoraTokens.s12),
            AppButton(
              key: const Key('payment-wait-leave'),
              label: 'payment.leave'.tr(),
              variant: AppButtonVariant.secondary,
              expanded: true,
              onPressed: () => _leave(paid: false),
            ),
          ],
        ),
      ),
    );
  }
}
