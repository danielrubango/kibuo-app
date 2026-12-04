import 'dart:async';

import 'package:flutter/material.dart';

import 'package:kibuo/ui/brand/kibuo_mark.dart';
import 'package:kibuo/ui/brand/kibuo_wordmark.dart';
import 'package:kibuo/ui/start/start_entrance.dart';
import 'package:kibuo/ui/theme/kibuo_colors.dart';

/// Shown when Kibuo really starts, right after Android's own start screen.
///
/// The logo sits exactly where Android drew it, so the hand-over does not
/// show; then the coin slips into the slot and the name appears. The screen
/// stays [minimum] at least, and longer while the app is not [ready]. Then
/// the first screen is built under the logo, which leaves only once that
/// screen says it shows its figures ([StartEntrance.tellReady]), or after
/// [longest]: the logo fades while the screen's blocks rise (canvas
/// DemarrageTA, 29 November 2026). Coming back from another app never
/// shows it.
class StartGate extends StatefulWidget {
  const StartGate({
    super.key,
    required this.child,
    this.ready,
    this.minimum = const Duration(milliseconds: 1500),
    this.longest = const Duration(seconds: 8),
  });

  /// What comes after: the PIN screen or Accueil.
  final Widget child;

  /// Completes when the app can open, e.g. once the database is open.
  final Future<void>? ready;

  final Duration minimum;

  /// The longest the logo waits for the first screen once the app is
  /// ready: every first screen says when it is, so this only keeps a
  /// screen that would not from holding the logo for ever (Accueil took
  /// more than 2 s on the emulator, 29 November 2026).
  final Duration longest;

  @override
  State<StartGate> createState() => _StartGateState();
}

class _StartGateState extends State<StartGate>
    with SingleTickerProviderStateMixin {
  /// The first screen is built, under the logo.
  bool _built = false;

  /// The way in is over: the logo is gone.
  bool _in = false;

  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: StartEntrance.duration,
  );
  Timer? _fallback;

  /// The logo keeps its coin's place when the first screen comes under it.
  final _logo = GlobalKey();

  @override
  void initState() {
    super.initState();
    // Count the minimum from the first frame on screen, not from start-up:
    // on a slow phone the first frame can take a while.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.wait([
        Future<void>.delayed(widget.minimum),
        if (widget.ready != null) widget.ready!,
      ]).then((_) {
        if (!mounted) return;
        setState(() => _built = true);
        _fallback = Timer(widget.longest, _go);
      });
    });
  }

  @override
  void dispose() {
    _fallback?.cancel();
    _entrance.dispose();
    super.dispose();
  }

  /// The first screen is ready: the way in starts.
  void _go() {
    if (!mounted || !_built || _entrance.isAnimating || _entrance.isCompleted) {
      return;
    }
    _fallback?.cancel();
    if (MediaQuery.disableAnimationsOf(context)) {
      _entrance.value = 1;
      setState(() => _in = true);
      return;
    }
    _entrance.forward().whenCompleteOrCancel(() {
      if (mounted) setState(() => _in = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_built) return StartScreen(key: _logo);
    // The same tree from first to last, the logo only leaving it: the first
    // screen is never built twice (seen on the emulator, 29 November 2026).
    return Stack(
      fit: StackFit.expand,
      children: [
        // Hidden under the logo: TalkBack does not read it yet.
        ExcludeSemantics(
          excluding: !_in,
          child: StartEntrance(
            animation: _entrance,
            ready: _go,
            child: widget.child,
          ),
        ),
        if (!_in)
          IgnorePointer(
            child: StartScreen(
              key: _logo,
              leaving: _entrance.drive(
                CurveTween(
                  curve: const Interval(
                    0,
                    StartEntrance.logoGone,
                    curve: Curves.easeOut,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class StartScreen extends StatefulWidget {
  const StartScreen({super.key, this.leaving});

  /// From 0 to 1 while the logo leaves (canvas DemarrageTA): it fades and
  /// shrinks to 94 %, the first screen showing through.
  final Animation<double>? leaving;

  /// Size of the 96 logo box. Android draws its start-screen logo
  /// (android/app/src/main/res/drawable/splash_icon.xml) at 288 dp for 108
  /// units, enlarged by 1.1: one logo unit is 288 / 108 × 1.1 dp.
  static const logoBox = 96 * 288 / 108 * 1.1;

  @override
  State<StartScreen> createState() => _StartScreenState();
}

class _StartScreenState extends State<StartScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else if (!_started) {
      _started = true;
      // Start once the logo is on screen, so the coin's slide is seen.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final centre = size.center(Offset.zero);
    // Android draws its logo at the phone's display size; past kibuo's 115 %
    // (ZoomCap), the same logo takes more of kibuo's units.
    final box =
        StartScreen.logoBox *
        View.of(context).devicePixelRatio /
        MediaQuery.devicePixelRatioOf(context);
    return Semantics(
      label: 'kibuo',
      container: true,
      excludeSemantics: true,
      child: AnimatedBuilder(
        animation: Listenable.merge([_controller, ?widget.leaving]),
        builder: (context, _) {
          final out = widget.leaving?.value ?? 0;
          // Canvas DemarrageE with C's piggy bank, in seconds.
          final sec = _controller.value * .9;
          double part(double from, double to, [Curve c = Curves.easeInOut]) =>
              c.transform(((sec - from) / (to - from)).clamp(0.0, 1.0));
          // The coin falls 4 units, bounces back to 2.4, settles at 3.
          final drop = sec < .30
              ? 4 * part(0, .30)
              : sec < .42
              ? 4 - 1.6 * part(.30, .42)
              : 2.4 + .6 * part(.42, .52);
          // The piggy bank takes the coin: flattened, then round again.
          final squash = sec < .52 ? part(.40, .52) : 1 - part(.52, .68);
          // The name grows a little and closes up its letters.
          final grow = part(.40, .85, const Cubic(.34, 1.56, .64, 1));
          final seen = part(.40, .85, Curves.linear);
          return Opacity(
            opacity: 1 - out,
            child: Material(
              color: KibuoColors.background,
              child: Transform.scale(
                scale: 1 - .06 * out,
                child: Stack(
                  children: [
                    Positioned(
                      left: centre.dx - box / 2,
                      top: centre.dy - box / 2,
                      width: box,
                      height: box,
                      child: CustomPaint(
                        painter: KibuoMarkPainter(
                          coinDrop: drop,
                          squash: squash,
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      // Under the circle, whose bottom is 25 units below centre.
                      top: centre.dy + box / 96 * 25 + 28,
                      child: Opacity(
                        opacity: seen,
                        child: Transform.scale(
                          scale: .85 + .15 * grow,
                          child: Center(
                            child: KibuoWordmark(letterSpacing: 8 - 8.5 * grow),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
