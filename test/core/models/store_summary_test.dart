import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/core/models/store_summary.dart';

void main() {
  test('parses all fields from the backend DtoStoreSummary', () {
    final s = StoreSummary.fromJson({
      'toShip': 2,
      'pendingRefunds': 1,
      'unansweredQuestions': 3,
      'lowStock': 4,
      'todaySales': 250.5,
    });
    expect(s.toShip, 2);
    expect(s.pendingRefunds, 1);
    expect(s.unansweredQuestions, 3);
    expect(s.lowStock, 4);
    expect(s.todaySales, 250.5);
  });

  test('parses int todaySales as double', () {
    final s = StoreSummary.fromJson({'todaySales': 0});
    expect(s.todaySales, isA<double>());
    expect(s.todaySales, 0.0);
  });

  test('missing fields default to 0', () {
    final s = StoreSummary.fromJson(<String, dynamic>{});
    expect(s.toShip, 0);
    expect(s.pendingRefunds, 0);
    expect(s.unansweredQuestions, 0);
    expect(s.lowStock, 0);
    expect(s.todaySales, 0.0);
  });

  test('empty is all zeros', () {
    expect(StoreSummary.empty.toShip, 0);
    expect(StoreSummary.empty.todaySales, 0.0);
  });
}
