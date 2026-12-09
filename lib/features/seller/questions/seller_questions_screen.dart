import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/product_question.dart';
import '../../../core/theme/motion.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/error_retry_view.dart';
import '../../shared/widgets/pressable.dart';
import '../../shared/widgets/skeleton.dart';
import '../../shared/widgets/staggered_entrance.dart';
import '../common/seller_meta.dart';
import '../refunds/sheet_parts.dart';
import 'answer_question_sheet.dart';
import 'segmented_tabs.dart';
import 'seller_questions_provider.dart';

/// Customer questions of the store: Unanswered / Answered tabs
/// (`/seller/questions?tab=`). Tap an unanswered one to answer it.
class SellerQuestionsScreen extends ConsumerStatefulWidget {
  const SellerQuestionsScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  ConsumerState<SellerQuestionsScreen> createState() =>
      _SellerQuestionsScreenState();
}

class _SellerQuestionsScreenState extends ConsumerState<SellerQuestionsScreen> {
  late int _tab = widget.initialTab.clamp(0, 1);

  Future<void> _answer(ProductQuestion q) async {
    final sent = await showAnswerQuestionSheet(context, question: q);
    if (sent != true || !mounted) return;
    ref.invalidate(sellerUnansweredQuestionsProvider);
    ref.invalidate(sellerAnsweredQuestionsProvider);
    showSellerSnack(context, 'seller.questions.toastSent'.tr());
  }

  @override
  Widget build(BuildContext context) {
    final open = ref.watch(sellerUnansweredQuestionsProvider);
    // Watched here so the answered list stays loaded while switching tabs.
    final done = ref.watch(sellerAnsweredQuestionsProvider);
    final openCount = open.valueOrNull?.length ?? 0;
    final openProvider = sellerUnansweredQuestionsProvider;
    final doneProvider = sellerAnsweredQuestionsProvider;
    final current = _tab == 0 ? open : done;
    final reduce = reduceMotion(context);
    return Scaffold(
      appBar: AppBar(title: Text('seller.questions.title'.tr())),
      body: Column(
        children: [
          SegmentedTabs(
            labels: [
              openCount > 0
                  ? '${'seller.questions.open'.tr()} ($openCount)'
                  : 'seller.questions.open'.tr(),
              'seller.questions.done'.tr(),
            ],
            selected: _tab,
            onChanged: (i) => setState(() => _tab = i),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: reduce ? Duration.zero : VendoraTokens.durBase,
              child: KeyedSubtree(
                key: ValueKey(_tab),
                child: current.when(
                  loading: () => ListView.separated(
                    physics: const NeverScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(VendoraTokens.screenPadding),
                    itemCount: 4,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: VendoraTokens.gridGap),
                    itemBuilder: (_, _) =>
                        const Skeleton(shape: SkeletonShape.listTile),
                  ),
                  error: (e, _) => ErrorRetryView(
                    error: e,
                    onRetry: () =>
                        ref.invalidate(_tab == 0 ? openProvider : doneProvider),
                  ),
                  data: (items) => _QuestionList(
                    items: items,
                    answeredTab: _tab == 1,
                    onAnswer: _answer,
                    onRefresh: () async {
                      final p = _tab == 0 ? openProvider : doneProvider;
                      ref.invalidate(p);
                      try {
                        await ref.read(p.future);
                      } catch (_) {
                        // Shown by the error view.
                      }
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuestionList extends StatelessWidget {
  const _QuestionList({
    required this.items,
    required this.answeredTab,
    required this.onAnswer,
    required this.onRefresh,
  });

  final List<ProductQuestion> items;
  final bool answeredTab;
  final ValueChanged<ProductQuestion> onAnswer;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return RefreshIndicator(
      color: t.primary,
      onRefresh: onRefresh,
      child: items.isEmpty
          ? LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: EmptyState(
                    icon: answeredTab
                        ? Icons.chat_bubble_outline_rounded
                        : Icons.check_circle_outline_rounded,
                    title:
                        (answeredTab
                                ? 'seller.questions.emptyDone'
                                : 'seller.questions.empty')
                            .tr(),
                    message: answeredTab
                        ? null
                        : 'seller.questions.emptySub'.tr(),
                  ),
                ),
              ),
            )
          : StaggerScope(
              child: ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  VendoraTokens.screenPadding,
                  VendoraTokens.s4,
                  VendoraTokens.screenPadding,
                  VendoraTokens.screenPadding,
                ),
                itemCount: items.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: VendoraTokens.gridGap),
                itemBuilder: (_, i) => staggerFirst(
                  index: i,
                  id: 'question-${items[i].id}',
                  variant: StaggerVariant.list,
                  child: _QuestionCard(
                    question: items[i],
                    onTap: answeredTab ? null : () => onAnswer(items[i]),
                  ),
                ),
              ),
            ),
    );
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({required this.question, this.onTap});

  final ProductQuestion question;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final answer = question.answerText;
    final meta = sellerMetaLine(
      context,
      customer: question.customerName,
      date: question.createdAt,
    );
    final card = Material(
      key: Key('question-card-${question.id}'),
      color: t.card,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(t.radiusCard),
      ),
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(VendoraTokens.s16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(t.radiusCard),
            boxShadow: t.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      question.productName ?? '',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: tt.titleSmall!.copyWith(color: t.fg),
                    ),
                  ),
                  if (onTap != null)
                    ExcludeSemantics(
                      child: Icon(Icons.chevron_right_rounded, color: t.muted),
                    ),
                ],
              ),
              if (meta != null) ...[
                const SizedBox(height: VendoraTokens.s4),
                Text(
                  meta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.bodySmall!.copyWith(color: t.muted),
                ),
              ],
              const SizedBox(height: VendoraTokens.s8),
              Text(
                question.questionText,
                style: tt.bodyMedium!.copyWith(color: t.fg),
              ),
              if (answer != null && answer.isNotEmpty) ...[
                const SizedBox(height: VendoraTokens.s12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(VendoraTokens.s12),
                  decoration: BoxDecoration(
                    color: t.soft,
                    borderRadius: BorderRadius.circular(t.radiusInput),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'seller.questions.yourAnswer'.tr(),
                        style: tt.labelSmall!.copyWith(color: t.muted),
                      ),
                      const SizedBox(height: VendoraTokens.s4),
                      Text(answer, style: tt.bodyMedium!.copyWith(color: t.fg)),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
    return onTap == null ? card : Pressable(child: card);
  }
}
