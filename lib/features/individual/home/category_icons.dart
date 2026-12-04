import 'package:flutter/material.dart';

const _byKeyword = <(String, IconData)>[
  ('phone', Icons.smartphone_rounded),
  ('electronic', Icons.devices_rounded),
  ('apparel', Icons.checkroom_rounded),
  ('shirt', Icons.checkroom_rounded),
  ('furniture', Icons.chair_rounded),
  ('light', Icons.lightbulb_outline_rounded),
  ('kitchen', Icons.kitchen_rounded),
  ('garden', Icons.yard_rounded),
  ('home', Icons.home_rounded),
  ('beauty', Icons.spa_rounded),
  ('skin', Icons.spa_rounded),
  ('hair', Icons.spa_rounded),
  ('book', Icons.menu_book_rounded),
  ('fiction', Icons.menu_book_rounded),
  ('programming', Icons.code_rounded),
  ('art', Icons.palette_rounded),
  ('beverage', Icons.local_cafe_rounded),
  ('food', Icons.restaurant_rounded),
  ('snack', Icons.restaurant_rounded),
  ('fitness', Icons.fitness_center_rounded),
  ('supplement', Icons.fitness_center_rounded),
  ('sport', Icons.sports_soccer_rounded),
  ('outdoor', Icons.terrain_rounded),
];

/// Icon for a category tile by name (case-insensitive keyword); generic
/// fallback for unknown names.
IconData categoryIconFor(String name) {
  final n = name.toLowerCase();
  for (final (keyword, icon) in _byKeyword) {
    if (n.contains(keyword)) return icon;
  }
  return Icons.category_rounded;
}
