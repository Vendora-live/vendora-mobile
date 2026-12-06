import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/api_response.dart';
import '../../../core/models/product_question.dart';
import '../../../core/services/question_service.dart';
import '../../shared/providers/paged_list_notifier.dart';

/// Questions of one product (family key = product id), answered or pending.
final productQuestionsProvider = AsyncNotifierProvider.autoDispose
    .family<ProductQuestionsNotifier, PagedState<ProductQuestion>, int>(
      ProductQuestionsNotifier.new,
    );

class ProductQuestionsNotifier extends PagedListNotifier<ProductQuestion, int> {
  @override
  Future<PageableResponse<ProductQuestion>> fetchPage(int page) =>
      ref.read(questionServiceProvider).getProductQuestions(arg, page: page);
}
