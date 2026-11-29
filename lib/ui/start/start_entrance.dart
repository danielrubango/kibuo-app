import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The way in from the start screen to the first screen (canvas
/// DemarrageTA, 29 November 2026): the logo fades while the first screen's
/// blocks rise one after the other. [StartGate] gives it; the first screen
/// says [ready] once it shows what it should, so it never appears empty.
class StartEntrance extends InheritedWidget {
  const StartEntrance({
    super.key,
    required this.animation,
    required this.ready,
    required super.child,
  });

  /// The whole way in: the logo's fade, then each block's rise.
  static const duration = Duration(milliseconds: 800);

  /// When the logo has faded, in the way in.
  static const logoGone = 250 / 800;

  /// From 0 to 1 over [duration], and complete for good once the way in is
  /// over.
  final Animation<double> animation;

  /// Called by the first screen once it shows its figures; once is enough.
  final VoidCallback ready;

  static StartEntrance? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<StartEntrance>();

  /// Tells the start that the first screen is ready, if one waits: from a
  /// callback, outside a build.
  static void tellReady(BuildContext context) {
    if (!context.mounted) return;
    context.getInheritedWidgetOfExactType<StartEntrance>()?.ready();
  }

  @override
  bool updateShouldNotify(StartEntrance old) =>
      animation != old.animation || ready != old.ready;
}

/// A block of the first screen, rising 18 from below as it appears, in
/// [order]: 80 ms after the block before, 0.35 s each, slowing down at the
/// end (canvas DemarrageTA). Without a start above it (tests), the block as
/// is.
class RiseIn extends StatelessWidget {
  const RiseIn({super.key, required this.order, required this.child});

  /// 0 for the top of the screen, then each block downwards; 5 for the
  /// bottom bar.
  final int order;
  final Widget child;

  static const _curve = Cubic(.2, .8, .2, 1);

  @override
  Widget build(BuildContext context) {
    final animation = StartEntrance.maybeOf(context)?.animation;
    // Once the way in is over, the same widgets at rest: changing them would
    // build the block again.
    if (animation == null) return child;
    final total = StartEntrance.duration.inMilliseconds;
    final end = math.min(1.0, (400 + 80 * order) / total);
    final begin = math.min(end, (50 + 80 * order) / total);
    final shown = animation.drive(
      CurveTween(curve: Interval(begin, end, curve: _curve)),
    );
    return FadeTransition(
      opacity: shown,
      child: AnimatedBuilder(
        animation: shown,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, 18 * (1 - shown.value)),
          child: child,
        ),
        child: child,
      ),
    );
  }
}
