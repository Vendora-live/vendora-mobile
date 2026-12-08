import 'package:flutter/material.dart';
import 'package:vendora_mobile/features/shared/widgets/star_rating.dart';
import 'test_app.dart';

void main() {
  themedGolden(
    'star_rating',
    () => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const StarRating(value: 4.5),
        const SizedBox(height: 8),
        const StarRating(value: 2),
        const SizedBox(height: 8),
        const StarRating.compact(value: 4.6, label: '4,6'),
        const SizedBox(height: 12),
        StarRatingInput(value: 4, onChanged: (_) {}),
        const SizedBox(height: 8),
        StarRatingInput(value: 0, onChanged: (_) {}, starSize: 20),
      ],
    ),
  );
}
