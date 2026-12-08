import 'package:flutter/material.dart';
import 'package:vendora_mobile/features/shared/widgets/reviewed_label.dart';
import 'test_app.dart';

void main() {
  themedGolden(
    'reviewed_label',
    () => const SizedBox(
      width: 220,
      child: ReviewedLabel(label: 'Store rated'),
    ),
  );
}
