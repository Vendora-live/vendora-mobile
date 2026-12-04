import 'package:flutter/material.dart';
import 'package:vendora_mobile/core/models/order.dart';
import 'package:vendora_mobile/features/shared/widgets/quantity_stepper.dart';
import 'package:vendora_mobile/features/shared/widgets/skeleton.dart';
import 'package:vendora_mobile/features/shared/widgets/status_badge.dart';
import 'test_app.dart';

void main() {
  themedGolden(
    'status_stepper_skeleton',
    () => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final s in OrderStatus.values) StatusBadge(status: s),
          ],
        ),
        const SizedBox(height: 12),
        QuantityStepper(value: 1, onChanged: (_) {}),
        const SizedBox(height: 12),
        const Skeleton(shape: SkeletonShape.listTile),
        const SizedBox(height: 8),
        const Row(
          children: [
            SizedBox(
              width: 159,
              child: Skeleton(shape: SkeletonShape.productCard),
            ),
            SizedBox(width: 10),
            Skeleton(shape: SkeletonShape.railCard),
          ],
        ),
        const SizedBox(height: 8),
        const Skeleton(shape: SkeletonShape.line),
        const SizedBox(height: 8),
        const Skeleton(shape: SkeletonShape.box, height: 40),
      ],
    ),
  );
}
