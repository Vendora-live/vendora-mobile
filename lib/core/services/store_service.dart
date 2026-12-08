import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/api_client.dart';
import '../api/app_exception.dart';
import '../api/endpoints.dart';
import '../models/api_response.dart';
import '../models/product.dart';
import '../models/store.dart';

final storeServiceProvider = Provider<StoreService>((ref) {
  return StoreService(ref.watch(dioProvider));
});

class StoreService {
  final Dio _dio;

  StoreService(this._dio);

  Map<String, dynamic> _payload(Response<dynamic> response) {
    final body = response.data as Map<String, dynamic>;
    final payload = body['payload'] as Map<String, dynamic>?;
    if (payload == null) throw const UnknownException();
    return payload;
  }

  Map<String, int> _paging(int page, int size) => {
    'pageNumber': page,
    'pageSize': size,
  };

  Future<PageableResponse<Store>> getStores({
    int page = 0,
    int size = 20,
  }) async {
    final response = await _dio.get(
      Endpoints.stores,
      queryParameters: _paging(page, size),
    );
    return PageableResponse.fromJson(_payload(response), Store.fromJson);
  }

  /// Stores the signed-in user already rated (all pages of my store
  /// reviews): the backend allows one review per store.
  Future<Set<int>> getMyReviewedStoreIds() async {
    const size = 50;
    final ids = <int>{};
    var page = 0;
    while (true) {
      final response = await _dio.get(
        Endpoints.myStoreReviews,
        queryParameters: _paging(page, size),
      );
      final result = PageableResponse.fromJson(
        _payload(response),
        StoreReview.fromJson,
      );
      ids.addAll(result.content.map((r) => r.storeId).whereType<int>());
      page++;
      if (page >= result.totalPages) return ids;
    }
  }

  Future<Store> getStore(int id) async {
    final response = await _dio.get(Endpoints.storeDetail(id));
    return Store.fromJson(_payload(response));
  }

  Future<PageableResponse<Product>> getStoreProducts(
    int storeId, {
    int page = 0,
    int size = 20,
  }) async {
    final response = await _dio.get(
      Endpoints.storeProducts(storeId),
      queryParameters: _paging(page, size),
    );
    return PageableResponse.fromJson(_payload(response), Product.fromJson);
  }

  Future<PageableResponse<StoreReview>> getReviews(
    int storeId, {
    int page = 0,
    int size = 10,
  }) async {
    final response = await _dio.get(
      Endpoints.storeReviews(storeId),
      queryParameters: _paging(page, size),
    );
    return PageableResponse.fromJson(_payload(response), StoreReview.fromJson);
  }

  Future<StoreScore> getScore(int storeId) async {
    final response = await _dio.get(Endpoints.storeScore(storeId));
    return StoreScore.fromJson(_payload(response));
  }

  /// Ratings are 1-5. An empty / blank comment is not sent.
  Future<StoreReview> createReview({
    required int storeId,
    required int deliveryRating,
    required int communicationRating,
    required int packagingRating,
    String? commentText,
  }) async {
    final comment = commentText?.trim() ?? '';
    final response = await _dio.post(
      Endpoints.storeReviewCreate,
      data: {
        'storeId': storeId,
        'deliveryRating': deliveryRating,
        'communicationRating': communicationRating,
        'packagingRating': packagingRating,
        if (comment.isNotEmpty) 'commentText': comment,
      },
    );
    return StoreReview.fromJson(_payload(response));
  }
}
