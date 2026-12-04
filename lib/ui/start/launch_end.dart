import 'dart:async';

import 'package:flutter/material.dart';

import 'package:kibuo/l10n/app_localizations.dart';
import 'package:kibuo/ui/brand/kibuo_mark.dart';
import 'package:kibuo/ui/start/start_entrance.dart';
import 'package:kibuo/ui/start/start_screen.dart';
import 'package:kibuo/ui/theme/kibuo_colors.dart';
import 'package:kibuo/ui/theme/kibuo_theme.dart';

/// The end of the first launch (canvas LancementFinB1, its fall
/// LancementChuteC1; DIRECTION, « Fin du premier lancement »). At
/// « Commencer », the step fades and the logo comes where the start shows
/// it. The coin lifts, then falls into the piggy bank, whose slot opens to
/// let it in, round and of its size. The piggy bank flattens as it takes
/// it, and « Tout est prêt » appears. Accueil then comes in as at the start
/// (transition A), once it shows its figures.
///
/// Before [playing], the [steps] alone. Accueil, the [child], is built under
/// the logo once the coin is in, and never built again. With animations
/// removed on the phone, no fall: Accueil as soon as it shows its figures
/// (PRODUCT, 4 December 2026).
class LaunchEnd extends StatefulWidget {
  const LaunchEnd({
    super.key,
    required this.playing,
    required this.steps,
    required this.child,
    this.longest = const Duration(seconds: 8),
  });

  /// « Commencer » was touched.
  final bool playing;

  /// The first launch's steps, faded out at « Commencer ».
  final Widget steps;

  /// Accueil.
  final Widget child;

  /// The longest the logo waits for Accueil once the coin has fallen, as at
  /// the start.
  final Duration longest;

  @override
  State<LaunchEnd> createState() => _LaunchEndState();
}

/// The end in seconds since « Commencer », from the board, whose loop
/// touches « Commencer » at 0.8 s.
abstract final class _At {
  /// The step has faded.
  static const stepGone = .30;

  /// The logo fades in, from 96 %.
  static const logoFrom = .10;
  static const logoTo = .40;

  /// The coin lifts 7 units, then falls 29, faster and faster.
  static const lift = .50;
  static const fall = .75;
  static const inside = 1.05;

  /// « Tout est prêt » rises 6 into its place.
  static const wordsFrom = 1.25;
  static const wordsTo = 1.50;

  /// The logo may leave.
  static const end = 1.80;
}

class _LaunchEndState extends State<LaunchEnd> with TickerProviderStateMixin {
  late final AnimationController _fall = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (_At.end * 1000).round()),
  );
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: StartEntrance.duration,
  );
  Timer? _fallback;
  var _started = false;

  /// Accueil is built, under the logo.
  var _built = false;

  /// Accueil shows its figures.
  var _ready = false;

  /// The end is over: the logo is gone.
  var _in = false;

  /// Animations removed on the phone: no fall. The step stays until Accueil
  /// shows its figures, then Accueil at once, as at the start.
  var _still = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _start();
  }

  @override
  void didUpdateWidget(LaunchEnd old) {
    super.didUpdateWidget(old);
    _start();
  }

  @override
  void dispose() {
    _fallback?.cancel();
    _fall.dispose();
    _entrance.dispose();
    super.dispose();
  }

  void _start() {
    if (!widget.playing || _started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _still = true;
      _built = true;
      _fallback = Timer(widget.longest, _leave);
      return;
    }
    _fall
      ..addListener(_whenInside)
      ..forward().whenCompleteOrCancel(_whenFallen);
  }

  /// The coin is in: Accueil gets ready under the logo.
  void _whenInside() {
    if (_built || _fall.value * _At.end < _At.inside) return;
    setState(() => _built = true);
  }

  void _whenFallen() {
    if (!mounted) return;
    if (!_built) setState(() => _built = true);
    _fallback = Timer(widget.longest, _leave);
    if (_ready) _leave();
  }

  /// Accueil says it shows its figures.
  void _whenReady() {
    _ready = true;
    if (_still || _fall.isCompleted) _leave();
  }

  void _leave() {
    if (!mounted || _entrance.isAnimating || _entrance.isCompleted) return;
    _fallback?.cancel();
    if (_still) {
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
    if (!widget.playing) return widget.steps;
    return PopScope(
      // Android's back does nothing while the coin falls (PRODUCT).
      canPop: _in,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (_built)
            // Hidden under the logo: TalkBack does not read it yet.
            ExcludeSemantics(
              key: const ValueKey('accueil'),
              excluding: !_in,
              child: StartEntrance(
                animation: _entrance,
                ready: _whenReady,
                child: widget.child,
              ),
            ),
          if (!_in)
            AnimatedBuilder(
              key: const ValueKey('end'),
              animation: Listenable.merge([_fall, _entrance]),
              builder: (context, _) => _end(context, _fall.value * _At.end),
            ),
        ],
      ),
    );
  }

  /// The end at [t] seconds, leaving as the start's logo does: it fades and
  /// shrinks to 94 % while Accueil's blocks rise.
  Widget _end(BuildContext context, double t) {
    final out = Curves.easeOut.transform(
      (_entrance.value / StartEntrance.logoGone).clamp(0.0, 1.0),
    );
    final centre = MediaQuery.sizeOf(context).center(Offset.zero);
    const box = StartScreen.logoBox;
    final logo = _part(t, _At.logoFrom, _At.logoTo);
    final words = _part(t, _At.wordsFrom, _At.wordsTo);
    return IgnorePointer(
      ignoring: _entrance.value > 0,
      child: AbsorbPointer(
        child: Opacity(
          opacity: 1 - out,
          child: Transform.scale(
            scale: 1 - .06 * out,
            child: Material(
              color: KibuoColors.background,
              child: Stack(
                children: [
                  if (t < _At.stepGone)
                    Positioned.fill(
                      child: ExcludeSemantics(
                        child: Opacity(
                          opacity: 1 - _part(t, 0, _At.stepGone),
                          child: widget.steps,
                        ),
                      ),
                    ),
                  Positioned(
                    left: centre.dx - box / 2,
                    top: centre.dy - box / 2,
                    width: box,
                    height: box,
                    child: Opacity(
                      opacity: logo,
                      child: Transform.scale(
                        scale: .96 + .04 * logo,
                        child: CustomPaint(
                          painter: KibuoMarkPainter(
                            coinDrop: _coinDrop(t),
                            squash: _squash(t),
                            slotOpen: _slotOpen(t),
                            rim: t < _At.fall,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (t >= _At.wordsFrom)
                    Positioned(
                      left: 0,
                      right: 0,
                      // 24 under the circle, 25 units below the centre.
                      top: centre.dy + box / 96 * 25 + 24,
                      child: Opacity(
                        opacity: words,
                        child: Transform.translate(
                          offset: Offset(0, 6 * (1 - words)),
                          child: Semantics(
                            liveRegion: true,
                            child: Text(
                              AppLocalizations.of(context).firstStartReady,
                              textAlign: TextAlign.center,
                              style: KibuoType.screenTitle,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// From 0 to 1 between [from] and [to] seconds, easing as the board does.
double _part(double t, double from, double to) =>
    Curves.ease.transform(((t - from) / (to - from)).clamp(0.0, 1.0));

/// Fast, then slowing down to 1: a cubic ease out, as the board's.
double _easeOut(double x) {
  final rest = 1 - x.clamp(0.0, 1.0);
  return 1 - rest * rest * rest;
}

/// Smoothly from 0 to 1, as the board's chute.
double _smooth(double x) {
  final s = x.clamp(0.0, 1.0);
  return s * s * (3 - 2 * s);
}

/// How far the coin is under its place in the logo: it lifts 7 units,
/// slowing down, then falls 29 as under gravity, deep enough that its edge
/// is gone into the slot too.
double _coinDrop(double t) {
  if (t <= _At.lift) return 0;
  if (t <= _At.fall) {
    final x = (t - _At.lift) / (_At.fall - _At.lift);
    return -7 * _easeOut(x);
  }
  if (t <= _At.inside) {
    final x = (t - _At.fall) / (_At.inside - _At.fall);
    return -7 + 29 * x * x;
  }
  return 22;
}

/// How far each end of the slot moves out: fully open before the coin
/// meets it, open while it goes in, closed again once it is in.
double _slotOpen(double t) {
  if (t <= .84 || t >= 1.10) return 0;
  if (t <= .92) return 3.5 * _easeOut((t - .84) / .08);
  if (t <= 1.00) return 3.5;
  return 3.5 * (1 - _smooth((t - 1.00) / .10));
}

/// The piggy bank takes the coin: flattened, then round again, as at the
/// start.
double _squash(double t) {
  if (t <= 1.00 || t >= 1.28) return 0;
  if (t <= 1.12) return _smooth((t - 1.00) / .12);
  return 1 - _smooth((t - 1.12) / .16);
}
