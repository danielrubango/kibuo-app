import 'package:flutter/widgets.dart';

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

/// Two cards side by side, [gap] apart and the same height; one under the
/// other in full width, [gap] apart too, when [fits] says a card would not
/// hold at half the width, its phrases on two lines and its amounts at
/// [smallestAmount] of their normal size (Je dois and On me doit).
class CardPair extends StatelessWidget {
  const CardPair({
    super.key,
    required this.first,
    required this.second,
    required this.fits,
  });

  static const gap = 8.0;

  final Widget first;
  final Widget second;

  /// Whether both cards hold at this width each.
  final bool Function(double width) fits;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => fits((box.maxWidth - gap) / 2)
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
          ),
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
