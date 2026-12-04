import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/core/models/api_response.dart';

void main() {
  group('ApiResponse.fromJson', () {
    test('parses the payload wrapper', () {
      final res = ApiResponse<Map<String, dynamic>>.fromJson(
        {
          'status': 200,
          'payload': {'id': 7, 'name': 'Lamp'},
        },
        (p) => p as Map<String, dynamic>,
      );

      expect(res.isSuccess, isTrue);
      expect(res.payload, {'id': 7, 'name': 'Lamp'});
    });

    test('keeps payload null when absent and reads error fields', () {
      final res = ApiResponse<String>.fromJson(
        {'status': 404, 'errorMessage': 'Not found', 'message': 'nope'},
        (p) => p as String,
      );

      expect(res.isSuccess, isFalse);
      expect(res.status, 404);
      expect(res.payload, isNull);
      expect(res.errorMessage, 'Not found');
      expect(res.message, 'nope');
    });

    test('defaults status to 500 when missing', () {
      final res = ApiResponse<String>.fromJson({}, null);
      expect(res.status, 500);
    });
  });

  group('PageableResponse.fromJson', () {
    // Backend RestPageableEntity: {content, pageNumber, pageSize, totalElement}.
    test('maps the backend page shape and derives totalPages', () {
      final page = PageableResponse<int>.fromJson(
        {
          'content': [
            {'v': 1},
            {'v': 2},
          ],
          'pageNumber': 1,
          'pageSize': 10,
          'totalElement': 25,
        },
        (m) => m['v'] as int,
      );

      expect(page.content, [1, 2]);
      expect(page.totalPages, 3);
      expect(page.totalElements, 25);
      expect(page.pageNumber, 1);
    });

    test('an empty page has zero pages', () {
      final page = PageableResponse<int>.fromJson(
        {'content': [], 'pageNumber': 0, 'pageSize': 10, 'totalElement': 0},
        (m) => m['v'] as int,
      );

      expect(page.totalPages, 0);
      expect(page.totalElements, 0);
    });
  });
}
