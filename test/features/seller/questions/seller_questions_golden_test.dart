import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/api_response.dart';
import 'package:vendora_mobile/core/models/product_question.dart';
import 'package:vendora_mobile/core/services/seller_service.dart';
import 'package:vendora_mobile/features/seller/questions/seller_questions_screen.dart';
import 'package:vendora_mobile/core/theme/seller_theme.dart';
import 'package:vendora_mobile/features/shared/providers/auth_provider.dart';

import '../../../support/screen_golden.dart';
import '../../../support/signed_in.dart';

class _MockSellerService extends Mock implements SellerService {}

ProductQuestion _q(int id, {String? answer}) => ProductQuestion(
  id: id,
  productId: 9,
  productName: 'Wireless headphones $id',
  questionText: 'Does it come with a charging cable?',
  answerText: answer,
  answered: answer != null,
);

/// Waits for the stored session before building the screen.
class _AuthReady extends ConsumerWidget {
  const _AuthReady({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(authInitProvider).hasValue ? child : const SizedBox.shrink();
}

void main() {
  final service = _MockSellerService();
  PageableResponse<ProductQuestion> page(List<ProductQuestion> c) =>
      PageableResponse(
        content: c,
        totalPages: 1,
        totalElements: c.length,
        pageNumber: 0,
      );
  when(
    () => service.getStoreQuestions(
      7,
      unansweredOnly: any(named: 'unansweredOnly'),
      page: any(named: 'page'),
      size: any(named: 'size'),
    ),
  ).thenAnswer((_) async => page([_q(1), _q(2)]));

  screenGolden(
    'seller_questions_screen',
    overrides: [
      sellerServiceProvider.overrideWithValue(service),
      ...signedInOverrides(role: 'CORPORATE', storeId: 7),
    ],
    home: () => Builder(
      builder: (context) => Theme(
        data: sellerTheme(Theme.of(context)),
        child: const _AuthReady(child: SellerQuestionsScreen()),
      ),
    ),
  );
}
