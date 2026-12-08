import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_stripe/flutter_stripe.dart';

/// The Stripe PaymentSheet sequence shared by checkout and order detail.
/// Throws [StripeException] when the user cancels or the payment fails.
Future<void> payWithStripe(String clientSecret) async {
  await Stripe.instance.initPaymentSheet(
    paymentSheetParameters: SetupPaymentSheetParameters(
      paymentIntentClientSecret: clientSecret,
      merchantDisplayName: 'Vendora',
      style: ThemeMode.dark,
    ),
  );
  await Stripe.instance.presentPaymentSheet();
}

/// Overridable in tests so no Stripe platform call runs.
final stripePaymentProvider =
    Provider<Future<void> Function(String clientSecret)>((_) => payWithStripe);
