import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/app_exception.dart';
import '../../../core/services/question_service.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/review_form_parts.dart';
import 'product_questions_controller.dart';

const int _maxQuestion = 500;

/// "Ask the seller" sheet (`POST /api/questions`, text <= 500). On success it
/// refreshes the product's questions and returns true; dismissed -> null.
Future<bool?> showAskQuestionSheet(
  BuildContext context, {
  required int productId,
  required String productName,
}) => showModalBottomSheet<bool>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) =>
      AskQuestionSheet(productId: productId, productName: productName),
);

class AskQuestionSheet extends ConsumerStatefulWidget {
  const AskQuestionSheet({
    super.key,
    required this.productId,
    required this.productName,
  });

  final int productId;
  final String productName;

  @override
  ConsumerState<AskQuestionSheet> createState() => AskQuestionSheetState();
}

class AskQuestionSheetState extends ConsumerState<AskQuestionSheet> {
  final _text = TextEditingController();
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref
          .read(questionServiceProvider)
          .ask(productId: widget.productId, questionText: _text.text);
      ref.invalidate(productQuestionsProvider(widget.productId));
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _sending = false;
          _error = appExceptionText(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return SingleChildScrollView(
      key: const Key('sheet.askQuestion'),
      padding: EdgeInsets.fromLTRB(
        VendoraTokens.screenPadding,
        0,
        VendoraTokens.screenPadding,
        MediaQuery.viewInsetsOf(context).bottom +
            MediaQuery.paddingOf(context).bottom +
            VendoraTokens.s24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('questions.askTitle'.tr(), style: tt.titleLarge),
          const SizedBox(height: VendoraTokens.s4),
          Text(
            widget.productName,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: tt.bodyMedium!.copyWith(color: t.muted),
          ),
          const SizedBox(height: VendoraTokens.s16),
          AppTextArea(
            key: const Key('question.text'),
            label: 'questions.fieldLabel'.tr(),
            helper: 'questions.publicHint'.tr(),
            controller: _text,
            maxLength: _maxQuestion,
            enabled: !_sending,
          ),
          const SizedBox(height: VendoraTokens.s16),
          AppButton(
            key: const Key('question.submit'),
            label: 'questions.submit'.tr(),
            expanded: true,
            loading: _sending,
            onPressed: _text.text.trim().isEmpty ? null : _submit,
          ),
          if (_error != null) ...[
            const SizedBox(height: VendoraTokens.s12),
            InlineFormError(key: const Key('question.error'), message: _error!),
          ],
        ],
      ),
    );
  }
}
