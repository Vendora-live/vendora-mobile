import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/app_exception.dart';
import '../../../core/models/product_question.dart';
import '../../../core/services/seller_service.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../shared/widgets/app_button.dart';
import '../refunds/sheet_parts.dart';

const int _maxAnswer = 1000;

/// Answer sheet (`PUT /api/questions/{id}/answer`): the product, the question
/// and a required answer (≤1000, the backend limit). True when sent.
Future<bool?> showAnswerQuestionSheet(
  BuildContext context, {
  required ProductQuestion question,
}) => showModalBottomSheet<bool>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) => _AnswerBody(question: question),
);

class _AnswerBody extends ConsumerStatefulWidget {
  const _AnswerBody({required this.question});

  final ProductQuestion question;

  @override
  ConsumerState<_AnswerBody> createState() => _AnswerBodyState();
}

class _AnswerBodyState extends ConsumerState<_AnswerBody> {
  final _controller = TextEditingController();
  bool _busy = false;
  String? _fieldError;
  String? _submitError;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy) return;
    final text = _controller.text.trim();
    if (text.isEmpty) {
      setState(() => _fieldError = 'seller.questions.error'.tr());
      return;
    }
    setState(() {
      _busy = true;
      _fieldError = null;
      _submitError = null;
    });
    try {
      await ref
          .read(sellerServiceProvider)
          .answerQuestion(questionId: widget.question.id, text: text);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      final message = appExceptionText(e);
      setState(() {
        _busy = false;
        _submitError = message;
      });
      showSellerSnack(context, message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final q = widget.question;
    return SellerSheetFrame(
      key: const Key('sheet.answerQuestion'),
      children: [
        Text('seller.questions.answerTitle'.tr(), style: tt.titleLarge),
        if (q.productName != null) ...[
          const SizedBox(height: VendoraTokens.s4),
          Text(q.productName!, style: tt.bodyMedium!.copyWith(color: t.muted)),
        ],
        const SizedBox(height: VendoraTokens.s12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(VendoraTokens.s12),
          decoration: BoxDecoration(
            color: t.soft,
            borderRadius: BorderRadius.circular(t.radiusInput),
          ),
          child: Text(
            q.questionText,
            style: tt.bodyMedium!.copyWith(color: t.fg),
          ),
        ),
        const SizedBox(height: VendoraTokens.s16),
        Text(
          'seller.questions.yourAnswer'.tr(),
          style: tt.labelLarge!.copyWith(color: t.fg),
        ),
        const SizedBox(height: VendoraTokens.s6),
        TextField(
          key: const Key('question-answer-field'),
          controller: _controller,
          enabled: !_busy,
          minLines: 3,
          maxLines: 6,
          maxLength: _maxAnswer,
          keyboardType: TextInputType.multiline,
          textInputAction: TextInputAction.newline,
          onChanged: (_) {
            if (_fieldError != null) setState(() => _fieldError = null);
          },
          decoration: InputDecoration(
            hintText: 'seller.questions.placeholder'.tr(),
            errorText: _fieldError,
          ),
        ),
        if (_submitError != null) ...[
          const SizedBox(height: VendoraTokens.s8),
          SheetErrorRow(message: _submitError!),
        ],
        const SizedBox(height: VendoraTokens.s16),
        AppButton(
          key: const Key('question-answer-send'),
          label: 'seller.common.send'.tr(),
          icon: Icons.send_rounded,
          expanded: true,
          loading: _busy,
          onPressed: _send,
        ),
      ],
    );
  }
}
