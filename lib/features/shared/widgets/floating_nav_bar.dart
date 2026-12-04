import 'package:flutter/material.dart';
import '../../../core/theme/motion.dart';
import '../../../core/theme/vendora_tokens.dart';

class FloatingNavItem {
  const FloatingNavItem({
    required this.icon,
    required this.label,
    this.badgeCount,
    this.selectedIcon,
  });

  final IconData icon;

  /// Filled variant shown when selected (defaults to [icon]).
  final IconData? selectedIcon;
  final String label;
  final int? badgeCount;
}

/// 60dp floating pill nav that sits above the system navigation.
class FloatingNavBar extends StatelessWidget {
  const FloatingNavBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  final List<FloatingNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          VendoraTokens.s12,
          0,
          VendoraTokens.s12,
          VendoraTokens.s12,
        ),
        child: Container(
          key: const Key('floatingNav.bar'),
          height: t.floatingBarHeight,
          decoration: BoxDecoration(
            color: t.card,
            borderRadius: BorderRadius.circular(t.radiusFloatingBar),
            boxShadow: t.floatingShadow,
          ),
          child: Stack(
            children: [
              _pill(context),
              Row(
                children: [
                  for (var i = 0; i < items.length; i++)
                    Expanded(child: _item(context, i)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  static const double _pillW = 46, _pillH = 28;

  /// Selected-tab highlight; slides to the new tab (same column layout as the
  /// items so it lines up with the icon row).
  Widget _pill(BuildContext context) {
    final t = context.tokens;
    final ls = Theme.of(context).textTheme.labelSmall!;
    final dur = reduceMotion(context) ? Duration.zero : VendoraTokens.durBase;
    return Positioned.fill(
      child: LayoutBuilder(
        builder: (context, box) {
          final left =
              (currentIndex + 0.5) * box.maxWidth / items.length - _pillW / 2;
          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                height: _pillH,
                width: box.maxWidth,
                child: Stack(
                  children: [
                    AnimatedPositioned(
                      key: const Key('floatingNav.pill'),
                      duration: dur,
                      curve: VendoraTokens.curveEnter,
                      left: left,
                      width: _pillW,
                      height: _pillH,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: t.soft,
                          borderRadius: BorderRadius.circular(t.radiusChip),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Reserves the label's height so the pill sits on the icon row.
              Opacity(opacity: 0, child: Text(' ', maxLines: 1, style: ls)),
            ],
          );
        },
      ),
    );
  }

  Widget _item(BuildContext context, int i) {
    final t = context.tokens;
    final ls = Theme.of(context).textTheme.labelSmall!;
    final item = items[i];
    final selected = i == currentIndex;
    final color = selected ? t.primary : t.muted;
    final count = item.badgeCount ?? 0;
    return Semantics(
      key: Key('floatingNav.item.$i'),
      button: true,
      selected: selected,
      label: count > 0 ? '${item.label}, $count' : item.label,
      excludeSemantics: true,
      child: InkWell(
        onTap: () => onTap(i),
        customBorder: const StadiumBorder(),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                SizedBox(
                  width: _pillW,
                  height: _pillH,
                  child: AnimatedSwitcher(
                    duration: reduceMotion(context)
                        ? Duration.zero
                        : VendoraTokens.durFast,
                    child: Icon(
                      selected ? (item.selectedIcon ?? item.icon) : item.icon,
                      key: ValueKey(selected),
                      size: 22,
                      color: color,
                    ),
                  ),
                ),
                if (count > 0)
                  Positioned(
                    top: -4,
                    right: -2,
                    child: _NavBadge(index: i, count: count),
                  ),
              ],
            ),
            Text(
              item.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ls.copyWith(color: color, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

/// Count badge that bumps (1 -> 1.25 -> 1) when the count increases.
class _NavBadge extends StatefulWidget {
  const _NavBadge({required this.index, required this.count});
  final int index;
  final int count;

  @override
  State<_NavBadge> createState() => _NavBadgeState();
}

class _NavBadgeState extends State<_NavBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: VendoraTokens.durFast + VendoraTokens.durBase,
  );
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: 1.25,
      ).chain(CurveTween(curve: VendoraTokens.curveEnter)),
      weight: VendoraTokens.durFast.inMilliseconds.toDouble(),
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.25,
        end: 1.0,
      ).chain(CurveTween(curve: VendoraTokens.curveEnter)),
      weight: VendoraTokens.durBase.inMilliseconds.toDouble(),
    ),
  ]).animate(_c);

  @override
  void didUpdateWidget(_NavBadge old) {
    super.didUpdateWidget(old);
    if (widget.count > old.count && !reduceMotion(context)) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final ls = Theme.of(context).textTheme.labelSmall!;
    return ScaleTransition(
      key: Key('floatingNav.badgeScale.${widget.index}'),
      scale: _scale,
      child: Container(
        constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: t.hot,
          borderRadius: BorderRadius.circular(t.radiusPill),
        ),
        child: Text(
          '${widget.count}',
          style: ls.copyWith(color: t.onHot, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}
