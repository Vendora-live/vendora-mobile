import 'package:flutter/material.dart';
import '../../../core/theme/vendora_tokens.dart';
import 'pressable.dart';

/// 52dp coloured circle (palette cycles by [index]) with an 11sp label.
class CategoryTile extends StatelessWidget {
  const CategoryTile({
    super.key,
    required this.index,
    required this.icon,
    required this.label,
    this.onTap,
  });

  final int index;
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final pair = t.tiles[index % t.tiles.length];
    return Pressable(
      enabled: onTap != null,
      child: SizedBox(
        width: 58,
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Ink(
                key: const Key('categoryTile.box'),
                width: t.categoryTileSize,
                height: t.categoryTileSize,
                decoration: BoxDecoration(
                  color: pair.bg,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: pair.fg),
              ),
              const SizedBox(height: VendoraTokens.s4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelSmall!.copyWith(
                  color: t.fg,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
