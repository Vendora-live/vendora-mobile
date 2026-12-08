import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/product_question.dart';
import '../../../core/services/seller_service.dart';
import '../../shared/providers/auth_provider.dart';

const _pageSize = 50;

Future<List<ProductQuestion>> _fetchAll(
  Ref ref, {
  required bool unansweredOnly,
}) async {
  final storeId = ref.watch(authProvider.select((u) => u!.storeId!));
  final service = ref.watch(sellerServiceProvider);
  final all = <ProductQuestion>[];
  var page = 0;
  while (true) {
    final result = await service.getStoreQuestions(
      storeId,
      unansweredOnly: unansweredOnly,
      page: page,
      size: _pageSize,
    );
    all.addAll(result.content);
    page++;
    if (page >= result.totalPages) return all;
  }
}

/// Questions still waiting for an answer (all pages).
final sellerUnansweredQuestionsProvider =
    FutureProvider.autoDispose<List<ProductQuestion>>(
      (ref) => _fetchAll(ref, unansweredOnly: true),
    );

/// Questions the store already answered (all store questions, filtered).
final sellerAnsweredQuestionsProvider =
    FutureProvider.autoDispose<List<ProductQuestion>>((ref) async {
      final all = await _fetchAll(ref, unansweredOnly: false);
      return [
        for (final q in all)
          if (q.answered) q,
      ];
    });
