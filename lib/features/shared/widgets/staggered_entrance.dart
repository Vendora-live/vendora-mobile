import 'dart:math' as math;
import 'package:flutter/widgets.dart';
import '../../../core/theme/motion.dart';
import '../../../core/theme/vendora_tokens.dart';

/// Remembers which items already played their entrance, so lazily built
/// lists (items disposed and rebuilt while scrolling) animate once per load,
/// not on every scroll. Place one above a list; items pass an `id`. Give it a
/// new key to start over (e.g. when a filter replaces the list).
class StaggerScope extends StatefulWidget {
  const StaggerScope({super.key, required this.child});

  final Widget child;

  static Set<Object>? _of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_StaggerMemory>()?.played;

  @override
  State<StaggerScope> createState() => _StaggerScopeState();
}

class _StaggerScopeState extends State<StaggerScope> {
  final Set<Object> _played = {};

  @override
  Widget build(BuildContext context) =>
      _StaggerMemory(played: _played, child: widget.child);
}

class _StaggerMemory extends InheritedWidget {
  const _StaggerMemory({required this.played, required super.child});

  final Set<Object> played;

  // The set is mutated in place and never drives rebuilds.
  @override
  bool updateShouldNotify(_StaggerMemory old) => false;
}

/// [StaggeredEntrance] for the first [StaggeredEntrance.maxStaggered] items
/// only; later items (further pages, off-screen tail) are returned as-is.
Widget staggerFirst({
  required int index,
  required Object id,
  required Widget child,
  StaggerVariant variant = StaggerVariant.grid,
}) => index >= StaggeredEntrance.maxStaggered
    ? child
    : StaggeredEntrance(index: index, id: id, variant: variant, child: child);

/// grid = tiles/product grids (back-out pop); list = rows (ease-out).
enum StaggerVariant { grid, list }

/// Entrance for the item at [index]: opacity 0->1, scale 0.92->1, y 16->0,
/// 380 ms after a delay of `min(index, 8) * 60 ms`. Plays once per mount;
/// reduced motion renders the final state immediately. One controller, no
/// timers (the delay is an Interval), so nothing can be left pending.
/// With an [id] under a [StaggerScope], an item that already played shows its
/// final state when it is rebuilt later.
class StaggeredEntrance extends StatefulWidget {
  const StaggeredEntrance({
    super.key,
    required this.index,
    required this.child,
    this.variant = StaggerVariant.grid,
    this.id,
  });

  final int index;
  final Object? id;
  final Widget child;
  final StaggerVariant variant;

  /// Items past this index share the same (capped) delay.
  static const int maxStaggered = 8;

  @override
  State<StaggeredEntrance> createState() => _StaggeredEntranceState();
}

class _StaggeredEntranceState extends State<StaggeredEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _t;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    final delay =
        VendoraTokens.stagger *
        math.min(widget.index, StaggeredEntrance.maxStaggered);
    final total = delay + VendoraTokens.durEnter;
    _c = AnimationController(vsync: this, duration: total);
    _t = CurvedAnimation(
      parent: _c,
      curve: Interval(
        delay.inMicroseconds / total.inMicroseconds,
        1,
        curve: widget.variant == StaggerVariant.grid
            ? VendoraTokens.curvePop
            : VendoraTokens.curveEnter,
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final played = widget.id == null ? null : StaggerScope._of(context);
    if (reduceMotion(context) || (played?.contains(widget.id) ?? false)) {
      _c.value = 1;
    } else {
      played?.add(widget.id!);
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _t,
    child: widget.child,
    builder: (context, child) {
      final v = _t.value;
      return Opacity(
        opacity: v.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, 16 * (1 - v)),
          child: Transform.scale(scale: 0.92 + 0.08 * v, child: child),
        ),
      );
    },
  );
}
