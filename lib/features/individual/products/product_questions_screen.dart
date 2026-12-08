import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/error_retry_view.dart';
import '../../shared/widgets/login_prompt.dart';
import '../../shared/widgets/paged_footer.dart';
import '../../shared/widgets/skeleton.dart';
import 'ask_question_sheet.dart';
import 'product_questions_controller.dart';
import 'products_controller.dart';
import 'question_tile.dart';

/// All questions of a product (paged) with an "Ask a question" button.
class ProductQuestionsScreen extends ConsumerWidget {
  const ProductQuestionsScreen({super.key, required this.productId});

  final int productId;

  Future<void> _ask(BuildContext context, WidgetRef ref) async {
    if (ref.read(authProvider) == null) {
      showLoginRequired(context);
      return;
    }
    final name =
        ref.read(productDetailProvider(productId)).valueOrNull?.name ?? '';
    final done = await showAskQuestionSheet(
      context,
      productId: productId,
      productName: name,
    );
    if (done == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('questions.submitted'.tr())),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(productQuestionsProvider(productId));
    final t = context.tokens;
    return Scaffold(
      appBar: AppBar(title: Text('questions.allTitle'.tr())),
      body: Column(
        children: [
          Expanded(
            child: async.when(
              loading: () => ListView.separated(
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.all(VendoraTokens.screenPadding),
                itemCount: 5,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: VendoraTokens.gridGap),
                itemBuilder: (_, _) =>
                    const Skeleton(shape: SkeletonShape.listTile),
              ),
              error: (e, _) => ErrorRetryView(
                error: e,
                onRetry: () =>
                    ref.invalidate(productQuestionsProvider(productId)),
              ),
              data: (s) => s.items.isEmpty
                  ? EmptyState(
                      icon: Icons.chat_bubble_outline_rounded,
                      title: 'questions.empty'.tr(),
                      message: 'questions.emptyHint'.tr(),
                    )
                  : RefreshIndicator(
                      color: t.primary,
                      onRefresh: () async {
                        ref.invalidate(productQuestionsProvider(productId));
                        await ref.read(
                          productQuestionsProvider(productId).future,
                        );
                      },
                      child: ListView.separated(
                        padding: const EdgeInsets.all(
                          VendoraTokens.screenPadding,
                        ),
                        itemCount: s.items.length + (s.hasMore ? 1 : 0),
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: VendoraTokens.gridGap),
                        itemBuilder: (context, i) => i == s.items.length
                            ? PagedFooter(
                                key: ValueKey(s.nextPage),
                                hasError: s.loadMoreError != null,
                                onLoadMore: () => ref
                                    .read(
                                      productQuestionsProvider(productId).notifier,
                                    )
                                    .loadMore(),
                              )
                            : QuestionTile(question: s.items[i]),
                      ),
                    ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(VendoraTokens.screenPadding),
              child: AppButton(
                key: const Key('questions.ask'),
                label: 'questions.ask'.tr(),
                icon: Icons.chat_bubble_outline_rounded,
                expanded: true,
                onPressed: () => _ask(context, ref),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
