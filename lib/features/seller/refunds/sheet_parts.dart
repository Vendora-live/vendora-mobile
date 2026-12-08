import 'package:flutter/material.dart';
import '../../../core/theme/vendora_tokens.dart';

/// Bottom-sheet body frame shared by the seller sheets: horizontal padding and
/// room for the keyboard.
class SellerSheetFrame extends StatelessWidget {
  const SellerSheetFrame({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(
      VendoraTokens.screenPadding,
      0,
      VendoraTokens.screenPadding,
      VendoraTokens.s24 + MediaQuery.viewInsetsOf(context).bottom,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    ),
  );
}

/// Inline "something failed" line (icon + text, never colour alone).
class SheetErrorRow extends StatelessWidget {
  const SheetErrorRow({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: Icon(Icons.error_outline_rounded, size: 18, color: t.error),
        ),
        const SizedBox(width: VendoraTokens.s6),
        Expanded(
          child: Text(
            message,
            style: Theme.of(
              context,
            ).textTheme.bodySmall!.copyWith(color: t.error),
          ),
        ),
      ],
    );
  }
}

/// Replaces any visible snackbar with [message].
void showSellerSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
