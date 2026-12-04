import 'package:flutter/widgets.dart';
import '../../../core/theme/motion.dart';
import '../../../core/theme/vendora_tokens.dart';

/// Press feedback: scales the child to 0.97 in 100 ms while a pointer is down.
/// Listens passively (never claims the gesture), so taps/scrolls still reach
/// the child. Transform only, so there is no layout shift. No-op when
/// [enabled] is false or motion is reduced.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.enabled = true});

  final Widget child;
  final bool enabled;

  static const double pressedScale = 0.97;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v && mounted) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.enabled && !reduceMotion(context);
    return Listener(
      onPointerDown: active ? (_) => _set(true) : null,
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: active && _down ? Pressable.pressedScale : 1,
        duration: active ? VendoraTokens.durPress : Duration.zero,
        curve: VendoraTokens.curveEnter,
        child: widget.child,
      ),
    );
  }
}
