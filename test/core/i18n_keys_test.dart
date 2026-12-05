import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, String> _flat(Map<String, dynamic> m, [String prefix = '']) => {
  for (final e in m.entries)
    if (e.value is Map<String, dynamic>)
      ..._flat(e.value as Map<String, dynamic>, '$prefix${e.key}.')
    else
      '$prefix${e.key}': '${e.value}',
};

Map<String, String> _load(String lang) => _flat(
  jsonDecode(File('assets/i18n/$lang.json').readAsStringSync())
      as Map<String, dynamic>,
);

void main() {
  final en = _load('en'), tr = _load('tr');

  test('EN and TR have the same keys', () {
    expect(
      en.keys.toSet().difference(tr.keys.toSet()),
      isEmpty,
      reason: 'missing in tr.json',
    );
    expect(
      tr.keys.toSet().difference(en.keys.toSet()),
      isEmpty,
      reason: 'missing in en.json',
    );
  });

  test('no empty translations', () {
    for (final m in [en, tr]) {
      expect(m.entries.where((e) => e.value.trim().isEmpty), isEmpty);
    }
  });

  test('named args match between EN and TR', () {
    final arg = RegExp(r'\{(\w+)\}');
    for (final k in en.keys) {
      final a = arg.allMatches(en[k]!).map((m) => m[1]).toSet();
      final b = arg.allMatches(tr[k] ?? '').map((m) => m[1]).toSet();
      expect(a, b, reason: k);
    }
  });
}
