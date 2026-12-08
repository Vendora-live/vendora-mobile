import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/api_client.dart';
import '../api/app_exception.dart';
import '../api/endpoints.dart';
import '../models/api_response.dart';
import '../models/order.dart';
import '../models/product.dart';
import '../models/product_question.dart';
import '../models/refund.dart';
import '../models/review.dart';
import '../models/shipment.dart';
import '../models/store_summary.dart';

final sellerServiceProvider = Provider<SellerService>((ref) {
  return SellerService(ref.watch(dioProvider));
});

/// Every HTTP call of the mobile seller panel (corporate users).
class SellerService {
  final Dio _dio;

  SellerService(this._dio);

  Map<String, dynamic> _map(Response response) {
    final payload = (response.data as Map<String, dynamic>)['payload'];
    if (payload is! Map<String, dynamic>) throw const UnknownException();
    return payload;
  }

  Map<String, int> _paging(int page, int size) => {
    'pageNumber': page,
    'pageSize': size,
  };

  Future<StoreSummary> getSummary(int storeId) async {
    final response = await _dio.get(Endpoints.storeSummary(storeId));
    return StoreSummary.fromJson(_map(response));
  }

  Future<PageableResponse<Order>> getStoreOrders(
    int storeId, {
    int page = 0,
    int size = 20,
  }) async {
    final response = await _dio.get(
      Endpoints.storeOrders(storeId),
      queryParameters: _paging(page, size),
    );
    return PageableResponse.fromJson(_map(response), Order.fromJson);
  }

  Future<Shipment> handToCarrier({
    required int subOrderId,
    required String warehouse,
  }) async {
    final response = await _dio.post(
      Endpoints.shipmentInitialize,
      data: {
        'childOrderId': subOrderId,
        'warehouse': warehouse,
        'mode': 'STANDARD',
      },
    );
    return Shipment.fromJson(_map(response));
  }

  Future<PageableResponse<RefundRequest>> getStoreRefunds(
    int storeId, {
    int page = 0,
    int size = 20,
  }) async {
    final response = await _dio.get(
      Endpoints.storeRefunds(storeId),
      queryParameters: _paging(page, size),
    );
    return PageableResponse.fromJson(_map(response), RefundRequest.fromJson);
  }

  Future<RefundRequest> approveRefund({
    required int refundId,
    required int storeId,
  }) async {
    final response = await _dio.patch(
      Endpoints.refundApprove(refundId),
      queryParameters: {'storeId': storeId},
    );
    return RefundRequest.fromJson(_map(response));
  }

  Future<RefundRequest> rejectRefund({
    required int refundId,
    required int storeId,
    required String reason,
  }) async {
    final response = await _dio.patch(
      Endpoints.refundReject(refundId),
      queryParameters: {'storeId': storeId},
      data: {'rejectionReason': reason},
    );
    return RefundRequest.fromJson(_map(response));
  }

  Future<PageableResponse<ProductQuestion>> getStoreQuestions(
    int storeId, {
    bool unansweredOnly = false,
    int page = 0,
    int size = 20,
  }) async {
    final response = await _dio.get(
      unansweredOnly
          ? Endpoints.storePendingQuestions(storeId)
          : Endpoints.storeQuestions(storeId),
      queryParameters: _paging(page, size),
    );
    return PageableResponse.fromJson(_map(response), ProductQuestion.fromJson);
  }

  Future<ProductQuestion> answerQuestion({
    required int questionId,
    required String text,
  }) async {
    final response = await _dio.put(
      Endpoints.questionAnswer(questionId),
      data: {'answerText': text},
    );
    return ProductQuestion.fromJson(_map(response));
  }

  Future<PageableResponse<Review>> getProductReviews(
    int storeId, {
    int page = 0,
    int size = 20,
  }) async {
    final response = await _dio.get(
      Endpoints.storeProductReviews(storeId),
      queryParameters: _paging(page, size),
    );
    return PageableResponse.fromJson(_map(response), Review.fromJson);
  }

  Future<PageableResponse<Product>> getProducts(
    int storeId, {
    int page = 0,
    int size = 100,
  }) async {
    final response = await _dio.get(
      Endpoints.storeProducts(storeId),
      queryParameters: _paging(page, size),
    );
    return PageableResponse.fromJson(_map(response), Product.fromJson);
  }

  /// The backend PUT replaces name/sku (required), so the current values are
  /// read first and sent back. `categoryId` is omitted: null keeps it.
  Future<Product> updatePriceStock({
    required int productId,
    required double price,
    required int stock,
  }) async {
    final current = _map(await _dio.get(Endpoints.productDetail(productId)));
    final response = await _dio.put(
      Endpoints.productDetail(productId),
      data: {
        'name': current['name'],
        'description': current['description'],
        'sku': current['sku'],
        'storeId': current['storeId'],
        'unitPrice': price,
        'stockQuantity': stock,
      },
    );
    return Product.fromJson(_map(response));
  }
}
