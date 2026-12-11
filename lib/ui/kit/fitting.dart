import 'dart:math' as math;

import 'package:flutter/material.dart' show kToolbarHeight;
import 'package:flutter/widgets.dart';
import 'package:kibuo/ui/theme/kibuo_theme.dart';

// When it does not fit (DIRECTION, « Quand ça ne tient pas »): kibuo
// rearranges rather than cut, only where something would be cut, so a
// screen stays as its board as long as everything holds.

/// The smallest an amount shrinks to before its cards rearrange: 90 % of
/// its normal size (owner, 4 December 2026), so Je dois and On me doit stay
/// side by side on a phone 360 wide with « 40 000 FC ».
const smallestAmount = .9;

/// How wide [text] is on one line, at the phone's text size, or as small
/// as an amount may get when [smallest] ([smallestAmount] of kibuo's normal
/// size, or less when the phone's text is smaller).
double textWidth(
  BuildContext context,
  InlineSpan text, {
  TextStyle? style,
  bool smallest = false,
}) {
  final scaler = MediaQuery.textScalerOf(context);
  final painter = TextPainter(
    text: TextSpan(
      style: DefaultTextStyle.of(context).style.merge(style),
      children: [text],
    ),
    textDirection: Directionality.of(context),
    textScaler: smallest ? scaler.clamp(maxScaleFactor: 1) : scaler,
    maxLines: 1,
  )..layout();
  final width = painter.width * (smallest ? smallestAmount : 1);
  painter.dispose();
  return width;
}

/// Whether [text] holds in [width] on at most [lines] lines, at the phone's
/// text size.
bool textHolds(
  BuildContext context,
  InlineSpan text,
  double width, {
  TextStyle? style,
  int lines = 1,
}) {
  if (width <= 0) return false;
  final painter = TextPainter(
    text: TextSpan(
      style: DefaultTextStyle.of(context).style.merge(style),
      children: [text],
    ),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: lines,
  )..layout(maxWidth: width);
  final holds = !painter.didExceedMaxLines;
  painter.dispose();
  return holds;
}

/// A file's [name], free to go to the next line after each « - » and « . »:
/// one long word that would otherwise break anywhere (« kibuo-2026-12-12-
/// 2104.kibuo »), on two lines rather than cut (DIRECTION, « Quand ça ne
/// tient pas »).
String fileName(String name) =>
    name.replaceAllMapped(RegExp('[-.]'), (m) => '${m[0]}\u200B');

/// A screen's bar for [title], [room] wide: Android's height while the
/// title holds on one line; else taller, the title on two lines rather
/// than cut (DIRECTION, « Quand ça ne tient pas »).
double barHeight(BuildContext context, String title, double room) {
  final painter = TextPainter(
    text: TextSpan(text: title, style: KibuoType.screenTitle),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 2,
  )..layout(maxWidth: math.max(room, 1));
  final lines = painter.computeLineMetrics().length;
  final height = painter.height;
  painter.dispose();
  return lines < 2 ? kToolbarHeight : math.max(kToolbarHeight, height + 16);
}

/// Two cards side by side, [gap] apart and the same height, or one under
/// the other in full width, [gap] apart too: Je dois and On me doit, which
/// decide by their words (DIRECTION, « Quand ça ne tient pas »).
class CardPair extends StatelessWidget {
  const CardPair({
    super.key,
    required this.first,
    required this.second,
    required this.sideBySide,
  });

  static const gap = 8.0;

  /// Each card's width side by side, in a row [width] wide.
  static double half(double width) => (width - gap) / 2;

  final Widget first;
  final Widget second;
  final bool sideBySide;

  @override
  Widget build(BuildContext context) => sideBySide
      ? IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: first),
              const SizedBox(width: gap),
              Expanded(child: second),
            ],
          ),
        )
      : Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            first,
            const SizedBox(height: gap),
            second,
          ],
        );
}

/// Texts on one line, spread over its width; when they do not fit, they
/// shrink together, [gap] apart, and nothing is cut: a line of amounts
/// (« Total 84 000 FC » and « dont projets 10 000 FC »).
class FitLine extends StatelessWidget {
  const FitLine({super.key, required this.children, this.gap = 12});

  final List<Widget> children;
  final double gap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: box.hasBoundedWidth ? box.maxWidth : 0,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final (i, child) in children.indexed) ...[
              if (i > 0) SizedBox(width: gap),
              child,
            ],
          ],
        ),
      ),
    ),
  );
}
