/// `DtoStore {id, name, status, ownerId}`.
class Store {
  final int id;
  final String name;
  final String? status;
  final int? ownerId;

  const Store({
    required this.id,
    required this.name,
    this.status,
    this.ownerId,
  });

  factory Store.fromJson(Map<String, dynamic> json) => Store(
    id: (json['id'] as num).toInt(),
    name: json['name'] as String? ?? '',
    status: json['status'] as String?,
    ownerId: (json['ownerId'] as num?)?.toInt(),
  );

  /// First letter of the name for the avatar (the backend has no store logo).
  String get initial {
    final n = name.trim();
    return n.isEmpty ? '?' : n.substring(0, 1).toUpperCase();
  }
}

/// `DtoStoreScore`: per-dimension averages, overall rating and review count.
class StoreScore {
  final double averageDelivery;
  final double averageCommunication;
  final double averagePackaging;
  final double overall;
  final int totalReviews;

  const StoreScore({
    this.averageDelivery = 0,
    this.averageCommunication = 0,
    this.averagePackaging = 0,
    this.overall = 0,
    this.totalReviews = 0,
  });

  factory StoreScore.fromJson(Map<String, dynamic> json) => StoreScore(
    averageDelivery: (json['averageDeliveryRating'] as num?)?.toDouble() ?? 0,
    averageCommunication:
        (json['averageCommunicationRating'] as num?)?.toDouble() ?? 0,
    averagePackaging: (json['averagePackagingRating'] as num?)?.toDouble() ?? 0,
    overall: (json['overallRating'] as num?)?.toDouble() ?? 0,
    totalReviews: (json['totalReviews'] as num?)?.toInt() ?? 0,
  );

  bool get hasReviews => totalReviews > 0;
}

/// `DtoStoreReview`; [reviewerName] is masked by the backend (`F*** D***`).
class StoreReview {
  final int id;
  final int? storeId;
  final String reviewerName;
  final int deliveryRating;
  final int communicationRating;
  final int packagingRating;
  final double averageRating;
  final String? commentText;
  final DateTime? createdAt;

  const StoreReview({
    required this.id,
    this.storeId,
    this.reviewerName = '',
    required this.deliveryRating,
    required this.communicationRating,
    required this.packagingRating,
    required this.averageRating,
    this.commentText,
    this.createdAt,
  });

  factory StoreReview.fromJson(Map<String, dynamic> json) => StoreReview(
    id: (json['id'] as num).toInt(),
    storeId: (json['storeId'] as num?)?.toInt(),
    reviewerName: json['reviewerName'] as String? ?? '',
    deliveryRating: (json['deliveryRating'] as num?)?.toInt() ?? 0,
    communicationRating: (json['communicationRating'] as num?)?.toInt() ?? 0,
    packagingRating: (json['packagingRating'] as num?)?.toInt() ?? 0,
    averageRating: (json['averageRating'] as num?)?.toDouble() ?? 0,
    commentText: json['commentText'] as String?,
    createdAt: DateTime.tryParse(json['createdAt'] as String? ?? ''),
  );
}
