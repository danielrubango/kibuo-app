import 'dart:async';

import 'package:flutter/material.dart';
import 'package:kibuo/ui/help/help_fingers.g.dart';
import 'package:kibuo/ui/kit/haptics.dart';
import 'package:kibuo/ui/theme/kibuo_colors.dart';

/// One image of a figure: a capture of kibuo, and where the finger goes on
/// it, a key of [helpFingers] (none on a still capture).
class HelpFrame {
  const HelpFrame(this.image, [this.finger]);

  /// « plus », « projects »: `assets/help/<language>-<palette>/<image>.webp`.
  final String image;
  final String? finger;
}

/// What an answer shows after one of its paragraphs (PRODUCT: Aide et
/// support, 7 December 2026): one capture, still, or several in turn, an
/// animation that shows where to touch.
class HelpFigure {
  const HelpFigure(this.frames, {required this.after});

  final List<HelpFrame> frames;

  /// The paragraph it follows, counted from 0.
  final int after;
}

/// A figure in its answer (canvas AideA1, AideA2): the capture at 60 %, in
/// the app's language and palette. Several captures follow one another,
/// 2.5 s each and in a loop, the finger's green ring on each and a dot per
/// step under them; a touch goes to the next. With the phone's animations
/// off, they only change at a touch, and the ring stays still.
class HelpFigureView extends StatefulWidget {
  const HelpFigureView({super.key, required this.figure});

  final HelpFigure figure;

  /// The captures' points across, and the share of them shown.
  static const captureWidth = 390.0;
  static const captureHeight = 844.0;
  static const scale = 0.6;

  @override
  State<HelpFigureView> createState() => _HelpFigureViewState();
}

class _HelpFigureViewState extends State<HelpFigureView>
    with SingleTickerProviderStateMixin {
  static const _step = Duration(milliseconds: 2500);
  static const _fade = Duration(milliseconds: 300);

  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1250),
  );
  Timer? _timer;
  var _index = 0;
  var _still = false;

  List<HelpFrame> get _frames => widget.figure.frames;
  bool get _moving => _frames.length > 1;

  String _folder(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode == 'en'
        ? 'en'
        : 'fr';
    return 'assets/help/$language-${KibuoColors.isNight ? 'nuit' : 'clair'}';
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.disableAnimationsOf(context);
    final folder = _folder(context);
    for (final frame in _frames) {
      precacheImage(AssetImage('$folder/${frame.image}.webp'), context);
    }
    if (_still) {
      _pulse.stop();
      _timer?.cancel();
    } else {
      if (!_pulse.isAnimating) _pulse.repeat();
      _schedule();
    }
  }

  void _schedule() {
    _timer?.cancel();
    if (!_moving || _still) return;
    _timer = Timer(_step, () {
      if (!mounted) return;
      setState(() => _index = (_index + 1) % _frames.length);
      _schedule();
    });
  }

  void _next() {
    Haptics.tap();
    setState(() => _index = (_index + 1) % _frames.length);
    _schedule();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const width = HelpFigureView.captureWidth * HelpFigureView.scale;
    const height = HelpFigureView.captureHeight * HelpFigureView.scale;
    final folder = _folder(context);
    final language = Localizations.localeOf(context).languageCode == 'en'
        ? 'en'
        : 'fr';
    final fade = _still ? Duration.zero : _fade;
    final shot = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: KibuoColors.background,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: KibuoColors.line),
        boxShadow: KibuoColors.isNight
            ? null
            : const [
                BoxShadow(
                  color: Color(0x1A0E1320),
                  blurRadius: 18,
                  offset: Offset(0, 6),
                ),
              ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          for (final (i, frame) in _frames.indexed)
            Positioned.fill(
              child: AnimatedOpacity(
                opacity: i == _index ? 1 : 0,
                duration: fade,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Image.asset(
                        '$folder/${frame.image}.webp',
                        fit: BoxFit.cover,
                        gaplessPlayback: true,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    ),
                    if (helpFingers[language]?[frame.finger] case final at?)
                      _Finger(
                        at: at * HelpFigureView.scale,
                        pulse: _pulse,
                        still: _still,
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
    return ExcludeSemantics(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_moving) GestureDetector(onTap: _next, child: shot) else shot,
          if (_moving) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < _frames.length; i++)
                  AnimatedContainer(
                    duration: fade,
                    width: 7,
                    height: 7,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i == _index
                          ? KibuoColors.accent
                          : KibuoColors.lineStrong,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Where to touch: a green dot, and a ring that widens from it while the
/// phone's animations are on.
class _Finger extends StatelessWidget {
  const _Finger({required this.at, required this.pulse, required this.still});

  final Offset at;
  final Animation<double> pulse;
  final bool still;

  @override
  Widget build(BuildContext context) {
    final accent = KibuoColors.accent;
    return Positioned(
      left: at.dx - 18,
      top: at.dy - 18,
      width: 36,
      height: 36,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: pulse,
            builder: (context, _) {
              final t = still ? 0.4 : pulse.value;
              return Transform.scale(
                scale: 0.6 + t,
                child: Opacity(
                  opacity: still ? 0.6 : (0.9 * (1 - t)).clamp(0, 1),
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: accent, width: 2),
                    ),
                  ),
                ),
              );
            },
          ),
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accent.withValues(alpha: 0.16),
              border: Border.all(color: accent, width: 2),
            ),
          ),
        ],
      ),
    );
  }
}
