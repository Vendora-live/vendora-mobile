import 'package:flutter/material.dart';
import 'package:vendora_mobile/features/shared/widgets/error_retry_view.dart';
import 'test_app.dart';

void main() {
  themedGolden(
    'error_retry_view',
    () => SizedBox(
      height: 220,
      child: ErrorRetryView(error: Exception('x'), onRetry: () {}),
    ),
  );
}
