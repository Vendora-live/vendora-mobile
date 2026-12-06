import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/vendora_tokens.dart';

/// Multi-line text field for reviews and questions: visible label above,
/// optional helper text left and a live "n/max" counter right under it.
class AppTextArea extends StatefulWidget {
  const AppTextArea({
    super.key,
    required this.label,
    required this.controller,
    required this.maxLength,
    this.helper,
    this.enabled = true,
    this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final int maxLength;
  final String? helper;
  final bool enabled;
  final ValueChanged<String>? onChanged;

  @override
  State<AppTextArea> createState() => _AppTextAreaState();
}

class _AppTextAreaState extends State<AppTextArea> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onText);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onText);
    super.dispose();
  }

  void _onText() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.label, style: tt.labelLarge!.copyWith(color: t.fg)),
        const SizedBox(height: VendoraTokens.s6),
        TextField(
          controller: widget.controller,
          enabled: widget.enabled,
          minLines: 3,
          maxLines: 6,
          keyboardType: TextInputType.multiline,
          textInputAction: TextInputAction.newline,
          inputFormatters: [LengthLimitingTextInputFormatter(widget.maxLength)],
          onChanged: widget.onChanged,
        ),
        const SizedBox(height: VendoraTokens.s6),
        Row(
          children: [
            Expanded(
              child: Text(
                widget.helper ?? '',
                style: tt.bodySmall!.copyWith(color: t.muted),
              ),
            ),
            Text(
              '${widget.controller.text.characters.length}/${widget.maxLength}',
              style: tt.bodySmall!.copyWith(color: t.muted),
            ),
          ],
        ),
      ],
    );
  }
}

/// Inline error under a form's button (the sheet stays open so the user can
/// fix it or just read why it failed).
class InlineFormError extends StatelessWidget {
  const InlineFormError({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return Semantics(
      liveRegion: true,
      container: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: t.error.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(t.radiusInput),
        ),
        child: Padding(
          padding: const EdgeInsets.all(VendoraTokens.s12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: Icon(
                  Icons.info_outline_rounded,
                  size: 20,
                  color: t.error,
                ),
              ),
              const SizedBox(width: VendoraTokens.s10),
              Expanded(
                child: Text(
                  message,
                  style: tt.bodyMedium!.copyWith(color: t.fg),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
