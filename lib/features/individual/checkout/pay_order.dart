import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/app_exception.dart';
import '../../../core/models/order.dart';
import '../../../core/models/payment.dart';
import '../../../core/services/order_service.dart';
import 'payment_page.dart';
import 'payment_wait_sheet.dart';
import 'stripe_payment.dart';

/// Pays [orderId] with [method]; shared by checkout and order detail. True
/// when paid, false when the buyer left the payment page unpaid. Throws
/// `StripeException` (cancelled / declined) and backend errors.
Future<bool> payOrder(
  BuildContext context,
  WidgetRef ref,
  int orderId,
  PaymentMethod method,
) async {
  final service = ref.read(orderServiceProvider);
  Future<bool> isPaid() async =>
      (await service.getOrder(orderId)).status == OrderStatus.PAID;

  if (method == PaymentMethod.stripe) {
    final stripe = ref.read(stripePaymentProvider);
    final String secret;
    try {
      secret = await service.createPaymentIntent(orderId);
    } catch (e) {
      // Free order, or paid before without the app knowing.
      final done = AppException.from(e);
      if (done is ValidationException &&
          done.errorKey == 'PAYMENT_ALREADY_COMPLETED' &&
          await isPaid()) {
        return true;
      }
      rethrow;
    }
    await stripe(secret);
    return true;
  }

  final page = ref.read(paymentPageProvider);
  final url = await service.createPayment(orderId, method);
  if (url == null) return isPaid();
  final uri = Uri.parse(url);
  await page.open(uri);
  if (!context.mounted) return false;
  final paid = await showPaymentWaitSheet(
    context,
    isPaid: isPaid,
    reopen: () => page.open(uri),
  );
  if (paid) await page.close();
  return paid;
}
