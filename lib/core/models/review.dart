/// `DtoReview`. [reviewerName] is masked by the backend (`F*** D***`).
class Review {
  final int id;
  final int productId;
  final int? userId;
  final String reviewerName;
  final int starRating;
  final String? commentText;
  final DateTime? createdAt;

  /// Reviewed product's name (seller product reviews); null when absent.
  final String? productName;

  const Review({
    required this.id,
    required this.productId,
    this.userId,
    this.reviewerName = '***',
    required this.starRating,
    this.commentText,
    this.createdAt,
    this.productName,
  });

  factory Review.fromJson(Map<String, dynamic> json) => Review(
    id: (json['id'] as num?)?.toInt() ?? 0,
    productId: (json['productId'] as num).toInt(),
    userId: (json['userId'] as num?)?.toInt(),
    reviewerName: json['reviewerName'] as String? ?? '***',
    starRating: (json['starRating'] as num?)?.toInt() ?? 0,
    commentText: json['commentText'],
    createdAt: DateTime.tryParse('${json['createdAt'] ?? ''}'),
    productName: json['productName']?.toString(),
  );
}
