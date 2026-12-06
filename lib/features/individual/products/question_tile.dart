import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../../core/models/product_question.dart';
import '../../../core/theme/vendora_tokens.dart';

/// One public question with the seller's answer, or a "waiting" note.
class QuestionTile extends StatelessWidget {
  const QuestionTile({super.key, required this.question});

  final ProductQuestion question;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final answer = question.answerText?.trim() ?? '';
    final hasAnswer = question.answered && answer.isNotEmpty;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(t.radiusInput),
        border: Border.all(color: t.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(VendoraTokens.s12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Line(
              icon: Icons.help_outline_rounded,
              color: t.softFg,
              child: Text(
                question.questionText,
                style: tt.bodyMedium!.copyWith(
                  color: t.fg,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: VendoraTokens.s8),
            if (hasAnswer)
              _Line(
                icon: Icons.storefront_rounded,
                color: t.primary,
                child: Text(answer, style: tt.bodyMedium!.copyWith(color: t.fg)),
              )
            else
              Padding(
                padding: const EdgeInsets.only(left: 28),
                child: Text(
                  'questions.pending'.tr(),
                  style: tt.bodySmall!.copyWith(color: t.muted),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.icon, required this.color, required this.child});

  final IconData icon;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ExcludeSemantics(child: Icon(icon, size: 20, color: color)),
      const SizedBox(width: VendoraTokens.s8),
      Expanded(child: child),
    ],
  );
}
