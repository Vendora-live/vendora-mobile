/// `DtoReview`. The backend sends no reviewer name, so screens show a
/// "verified buyer" label.
class Review {
  final int id;
  final int productId;
  final int? userId;
  final int starRating;
  final String? commentText;
  final DateTime? createdAt;

  const Review({
    required this.id,
    required this.productId,
    this.userId,
    required this.starRating,
    this.commentText,
    this.createdAt,
  });

  factory Review.fromJson(Map<String, dynamic> json) => Review(
    id: (json['id'] as num?)?.toInt() ?? 0,
    productId: (json['productId'] as num).toInt(),
    userId: (json['userId'] as num?)?.toInt(),
    starRating: (json['starRating'] as num?)?.toInt() ?? 0,
    commentText: json['commentText'],
    createdAt: DateTime.tryParse('${json['createdAt'] ?? ''}'),
  );
}
