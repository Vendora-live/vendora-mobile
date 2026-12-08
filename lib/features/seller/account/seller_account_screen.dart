import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/vendora_tokens.dart';

/// Placeholder: Wave 1/2 replaces the body.
class SellerAccountScreen extends StatelessWidget {
  const SellerAccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(VendoraTokens.s16),
        child: Text(
          'seller.account.title'.tr(),
          style: Theme.of(context).textTheme.headlineSmall,
        ),
      ),
    );
  }
}
