import 'package:flutter/material.dart';
import 'package:vendora_mobile/features/shared/widgets/app_button.dart';
import 'package:vendora_mobile/features/shared/widgets/app_text_field.dart';
import 'package:vendora_mobile/features/shared/widgets/price_text.dart';
import 'test_app.dart';

void main() {
  themedGolden(
    'buttons_fields_price',
    () => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        AppButton(label: 'Primary', expanded: true, onPressed: () {}),
        const SizedBox(height: 8),
        AppButton(
          label: 'Secondary',
          variant: AppButtonVariant.secondary,
          expanded: true,
          onPressed: () {},
        ),
        const SizedBox(height: 8),
        AppButton(
          label: 'Destructive',
          variant: AppButtonVariant.destructive,
          expanded: true,
          onPressed: () {},
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            AppButton(
              label: 'Text',
              variant: AppButtonVariant.text,
              onPressed: () {},
            ),
            const AppButton(label: 'Disabled', onPressed: null),
          ],
        ),
        const SizedBox(height: 12),
        const AppTextField(label: 'Email', hint: 'you@example.com'),
        const SizedBox(height: 8),
        const AppTextField(
          label: 'Password',
          obscure: true,
          toggleTooltip: 'Show',
          errorText: 'Too short',
        ),
        const SizedBox(height: 12),
        const Row(
          children: [
            PriceText(12.5, size: PriceSize.small),
            SizedBox(width: 12),
            PriceText(1299.5),
            SizedBox(width: 12),
            PriceText(1299.5, size: PriceSize.large),
          ],
        ),
      ],
    ),
  );
}
