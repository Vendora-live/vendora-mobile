import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:vendora_mobile/core/services/question_service.dart';

const _q = {
  'id': 5,
  'productId': 11,
  'productName': 'Headphones',
  'questionText': 'Works with iPhone?',
  'answered': false,
};

void main() {
  late Dio dio;
  late DioAdapter adapter;
  late QuestionService service;

  setUp(() {
    dio = Dio(BaseOptions(baseUrl: 'http://test.local'));
    adapter = DioAdapter(dio: dio);
    dio.httpClientAdapter = adapter;
    service = QuestionService(dio);
  });

  test('getProductQuestions -> GET /api/questions/product/{id}', () async {
    adapter.onGet(
      '/api/questions/product/11',
      (s) => s.reply(200, {
        'payload': {
          'content': [_q],
          'pageNumber': 0,
          'pageSize': 10,
          'totalElement': 1,
        },
      }),
      queryParameters: {'pageNumber': 0, 'pageSize': 10},
    );
    final page = await service.getProductQuestions(11);
    expect(page.content.single.questionText, 'Works with iPhone?');
  });

  test('ask -> POST /api/questions {productId, questionText}', () async {
    adapter.onPost(
      '/api/questions',
      (s) => s.reply(200, {'payload': _q}),
      data: {'productId': 11, 'questionText': 'Works with iPhone?'},
    );
    final q = await service.ask(
      productId: 11,
      questionText: ' Works with iPhone? ',
    );
    expect(q.id, 5);
  });
}
