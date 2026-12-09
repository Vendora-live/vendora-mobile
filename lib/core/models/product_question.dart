/// `DtoProductQuestion`: a public question, answered by the store or pending.
class ProductQuestion {
  final int id;
  final int productId;
  final String? productName;
  final String questionText;
  final String? answerText;
  final DateTime? answeredAt;
  final bool answered;

  /// Masked asker name from the backend; null when absent.
  final String? customerName;
  final DateTime? createdAt;

  const ProductQuestion({
    required this.id,
    required this.productId,
    this.productName,
    required this.questionText,
    this.answerText,
    this.answeredAt,
    required this.answered,
    this.customerName,
    this.createdAt,
  });

  factory ProductQuestion.fromJson(Map<String, dynamic> json) =>
      ProductQuestion(
        id: (json['id'] as num?)?.toInt() ?? 0,
        productId: (json['productId'] as num).toInt(),
        productName: json['productName'],
        questionText: json['questionText'] ?? '',
        answerText: json['answerText'],
        answeredAt: DateTime.tryParse('${json['answeredAt'] ?? ''}'),
        answered: json['answered'] == true,
        customerName: json['customerName']?.toString(),
        createdAt: DateTime.tryParse('${json['createdAt'] ?? ''}'),
      );
}
