/// Backend `DtoStoreSummary`: the counters on the seller's Today tab.
class StoreSummary {
  final int toShip;
  final int pendingRefunds;
  final int unansweredQuestions;
  final int lowStock;
  final double todaySales;

  const StoreSummary({
    required this.toShip,
    required this.pendingRefunds,
    required this.unansweredQuestions,
    required this.lowStock,
    required this.todaySales,
  });

  static const empty = StoreSummary(
    toShip: 0,
    pendingRefunds: 0,
    unansweredQuestions: 0,
    lowStock: 0,
    todaySales: 0,
  );

  factory StoreSummary.fromJson(Map<String, dynamic> json) => StoreSummary(
    toShip: (json['toShip'] as num?)?.toInt() ?? 0,
    pendingRefunds: (json['pendingRefunds'] as num?)?.toInt() ?? 0,
    unansweredQuestions: (json['unansweredQuestions'] as num?)?.toInt() ?? 0,
    lowStock: (json['lowStock'] as num?)?.toInt() ?? 0,
    todaySales: (json['todaySales'] as num?)?.toDouble() ?? 0,
  );
}
