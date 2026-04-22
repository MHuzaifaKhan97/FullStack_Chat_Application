import 'package:flutter/material.dart';

/// A reusable entrance animation that fades in and slides up **once**.
///
/// Uses a [StatefulWidget] + [AnimationController] so the animation fires
/// only in [initState] and never replays on parent rebuilds.
/// [delay] (ms) staggers the start; it is added to the base 400 ms duration.
class EntranceAnimation extends StatefulWidget {
  final Widget child;
  final int delay;

  const EntranceAnimation({super.key, required this.child, this.delay = 0});

  @override
  State<EntranceAnimation> createState() => _EntranceAnimationState();
}

class _EntranceAnimationState extends State<EntranceAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _opacity;
  late final Animation<double> _slide;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 400 + widget.delay),
    );
    final curved = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic);
    _opacity = curved;
    _slide = Tween<double>(begin: 20.0, end: 0.0).animate(curved);
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) => Opacity(
        opacity: _opacity.value.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, _slide.value),
          child: child,
        ),
      ),
      child: widget.child,
    );
  }
}
