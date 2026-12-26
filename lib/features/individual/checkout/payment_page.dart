import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// The provider's payment page in a browser tab over the app; overridable in
/// tests.
class PaymentPage {
  const PaymentPage();

  Future<bool> open(Uri page) =>
      launchUrl(page, mode: LaunchMode.inAppBrowserView);

  /// Works on iOS; Android leaves the tab open, the buyer closes it.
  Future<void> close() => closeInAppWebView();
}

final paymentPageProvider = Provider<PaymentPage>((_) => const PaymentPage());
