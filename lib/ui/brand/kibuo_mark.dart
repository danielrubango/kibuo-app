import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'package:kibuo/ui/theme/kibuo_colors.dart';

/// The Kibuo logo without its night background: the mint piggy bank with the
/// amber coin rising a third above it. Drawn on the 96 logo box of
/// `docs/design/logos/kibuo-logo.svg`, whose big circle sits on the exact
/// centre of the box.
///
/// [coinDrop] moves the coin down into the slot, in logo units; the part that
/// enters the slot is hidden by it. [squash] (0 to 1) flattens the piggy
/// bank a little from its base, as when it takes the coin. [slotOpen] moves
/// each end of the slot out, in logo units, so that the whole coin goes in,
/// round and of its size; the slot keeps its round ends (canvas
/// LancementChuteC1). [rim] draws the coin's edge along the slot, as in the
/// logo at rest; while the coin goes in, the slot's top is its edge.
///
/// The coin goes on one unit under the slot's flat top, which covers it: no
/// light line between them (DIRECTION, « Fin du premier lancement »).
///
/// Its ink stays the same in both themes (DIRECTION, `LogoTeinteA`): at
/// night, the coin's edge and the slot melt into the background.
class KibuoMarkPainter extends CustomPainter {
  const KibuoMarkPainter({
    this.coinDrop = 0,
    this.squash = 0,
    this.slotOpen = 0,
    this.rim = true,
  });

  final double coinDrop;
  final double squash;
  final double slotOpen;
  final bool rim;

  static const _coinY = 27.0;
  static const _coinR = 10.0;
  static const _slotTop = 35.0;
  static const _slotBottom = 40.0;
  static const _slotLeft = 37.0;
  static const _slotRight = 59.0;
  static const _slotRadius = 2.5;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / 96, size.height / 96)
      // Flattened from the base of the circle: 3 % wider, 4 % lower.
      ..save()
      ..translate(48, 73)
      ..scale(1 + .03 * squash, 1 - .04 * squash)
      ..translate(-48, -73)
      ..drawCircle(const Offset(48, 48), 25, Paint()..color = KibuoColors.mint)
      ..restore();

    // Where the coin shows: above the slot, and one unit under its flat top.
    final left = _slotLeft - slotOpen;
    final right = _slotRight + slotOpen;
    final shown = Path()
      ..moveTo(0, 0)
      ..lineTo(96, 0)
      ..lineTo(96, _slotTop)
      ..lineTo(right - _slotRadius, _slotTop)
      ..lineTo(right - _slotRadius, _slotTop + 1)
      ..lineTo(left + _slotRadius, _slotTop + 1)
      ..lineTo(left + _slotRadius, _slotTop)
      ..lineTo(0, _slotTop)
      ..close();
    final coinY = _coinY + coinDrop;
    final edge = Paint()
      ..color = KibuoColors.onMint
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    canvas
      ..save()
      ..clipPath(shown)
      ..drawCircle(Offset(48, coinY), _coinR, Paint()..color = KibuoColors.coin)
      ..drawCircle(Offset(48, coinY), _coinR, edge);
    // The coin's edge along the slot, as in the logo.
    final dy = _slotTop - coinY;
    if (rim && dy.abs() < _coinR) {
      final half = math.sqrt(_coinR * _coinR - dy * dy);
      canvas.drawLine(
        Offset(48 - half, _slotTop),
        Offset(48 + half, _slotTop),
        edge,
      );
    }
    canvas
      ..drawLine(
        Offset(45, coinY + 1.5),
        Offset(51, coinY + 1.5),
        Paint()
          ..color = KibuoColors.onMint.withValues(alpha: .45)
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round,
      )
      ..restore()
      ..drawRRect(
        RRect.fromLTRBR(
          left,
          _slotTop,
          right,
          _slotBottom,
          const Radius.circular(_slotRadius),
        ),
        Paint()..color = KibuoColors.onMint,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(KibuoMarkPainter old) =>
      old.coinDrop != coinDrop ||
      old.squash != squash ||
      old.slotOpen != slotOpen ||
      old.rim != rim;
}
