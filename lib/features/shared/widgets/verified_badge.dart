import 'package:flutter/material.dart';
import '../../../core/theme/vendora_tokens.dart';

/// Small gold box with a white check. Decorative: always pair it with a
/// visible "Verified buyer" label, which carries the meaning.
class VerifiedBadge extends StatelessWidget {
  const VerifiedBadge({super.key, this.size = 16});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: VendoraTokens.verifiedBadge,
          borderRadius: BorderRadius.circular(size / 4),
        ),
        child: Icon(
          Icons.check_rounded,
          size: size * 0.75,
          color: VendoraTokens.onVerifiedBadge,
        ),
      ),
    );
  }
}
