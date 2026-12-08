import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/api_client.dart';
import '../api/app_exception.dart';
import '../api/endpoints.dart';
import '../models/api_response.dart';
import '../models/product_question.dart';

final questionServiceProvider = Provider<QuestionService>((ref) {
  return QuestionService(ref.watch(dioProvider));
});

/// Product Q&A (reading is public; asking needs an INDIVIDUAL account).
class QuestionService {
  final Dio _dio;

  QuestionService(this._dio);

  Future<PageableResponse<ProductQuestion>> getProductQuestions(
    int productId, {
    int page = 0,
    int size = 10,
  }) async {
    final response = await _dio.get(
      Endpoints.productQuestions(productId),
      queryParameters: {'pageNumber': page, 'pageSize': size},
    );
    final payload = _payload(response.data);
    if (payload is! Map<String, dynamic>) throw const UnknownException();
    return PageableResponse.fromJson(payload, ProductQuestion.fromJson);
  }

  Future<ProductQuestion> ask({
    required int productId,
    required String questionText,
  }) async {
    final response = await _dio.post(
      Endpoints.questions,
      data: {'productId': productId, 'questionText': questionText.trim()},
    );
    final payload = _payload(response.data);
    if (payload is! Map<String, dynamic>) throw const UnknownException();
    return ProductQuestion.fromJson(payload);
  }

  static Object? _payload(Object? data) =>
      data is Map<String, dynamic> ? data['payload'] : null;
}
