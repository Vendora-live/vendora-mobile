import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/api_client.dart';
import '../api/app_exception.dart';
import '../api/endpoints.dart';
import '../models/api_response.dart';
import '../models/review.dart';

final reviewServiceProvider = Provider<ReviewService>((ref) {
  return ReviewService(ref.watch(dioProvider));
});

/// Product reviews (reading is public; writing needs a DELIVERED purchase).
class ReviewService {
  final Dio _dio;

  ReviewService(this._dio);

  Future<PageableResponse<Review>> getProductReviews(
    int productId, {
    int page = 0,
    int size = 10,
  }) async {
    final response = await _dio.get(
      Endpoints.productReviews(productId),
      queryParameters: {'pageNumber': page, 'pageSize': size},
    );
    final payload = _payload(response.data);
    if (payload is! Map<String, dynamic>) throw const UnknownException();
    return PageableResponse.fromJson(payload, Review.fromJson);
  }

  /// Products the signed-in user already reviewed (all pages of my-reviews):
  /// the backend allows one review per product.
  Future<Set<int>> getMyReviewedProductIds() async {
    const size = 50;
    final ids = <int>{};
    var page = 0;
    while (true) {
      final response = await _dio.get(
        Endpoints.myReviews,
        queryParameters: {'pageNumber': page, 'pageSize': size},
      );
      final payload = _payload(response.data);
      if (payload is! Map<String, dynamic>) throw const UnknownException();
      final result = PageableResponse.fromJson(payload, Review.fromJson);
      ids.addAll(result.content.map((r) => r.productId));
      page++;
      if (page >= result.totalPages) return ids;
    }
  }

  Future<Review> create({
    required int productId,
    required int starRating,
    String? commentText,
  }) async {
    final comment = commentText?.trim();
    final response = await _dio.post(
      Endpoints.reviews,
      data: {
        'productId': productId,
        'starRating': starRating,
        if (comment != null && comment.isNotEmpty) 'commentText': comment,
      },
    );
    final payload = _payload(response.data);
    if (payload is! Map<String, dynamic>) throw const UnknownException();
    return Review.fromJson(payload);
  }

  static Object? _payload(Object? data) =>
      data is Map<String, dynamic> ? data['payload'] : null;
}
