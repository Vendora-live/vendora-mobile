import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/features/individual/home/category_icons.dart';

void main() {
  test('maps known names case-insensitively', () {
    expect(categoryIconFor('Electronics'), Icons.devices_rounded);
    expect(categoryIconFor('SMARTPHONES'), Icons.smartphone_rounded);
    expect(categoryIconFor('Home & Garden'), Icons.yard_rounded);
  });

  test('unknown names fall back', () {
    expect(categoryIconFor('Zzz'), Icons.category_rounded);
    expect(categoryIconFor(''), Icons.category_rounded);
  });
}
