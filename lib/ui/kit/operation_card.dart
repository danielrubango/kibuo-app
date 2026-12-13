import 'package:flutter/material.dart';
import 'package:kibuo/ui/kit/dashed_border.dart';
import 'package:kibuo/ui/theme/kibuo_colors.dart';
import 'package:kibuo/ui/theme/kibuo_theme.dart';

/// The top of an operation that is not one yet (canvas
/// OperationCarteBrouillon, OperationCarteIgnoree; the planned one's card):
/// dashed, 22 round, its tile, name and status, the amount in large, and
/// a chip with its date.
class OperationHero extends StatelessWidget {
  const OperationHero({
    super.key,
    required this.tile,
    required this.title,
    required this.status,
    required this.amount,
    required this.chip,
    this._statusColor,
    this._amountColor,
    this.struck = false,
    this._background,
    this._dash,
  });

  final Widget tile;
  final String title;
  final String status;
  final Color? _statusColor;

  Color get statusColor => _statusColor ?? KibuoColors.inkSecondary;
  final String amount;
  final Color? _amountColor;

  Color get amountColor => _amountColor ?? KibuoColors.ink;

  /// An ignored one: the amount struck through.
  final bool struck;
  final String chip;
  final Color? _background;

  Color get background => _background ?? KibuoColors.surface;
  final Color? _dash;

  Color get dash => _dash ?? KibuoColors.line;

  @override
  Widget build(BuildContext context) {
    return DashedBorder(
      radius: KibuoTheme.radiusFeatured,
      color: dash,
      width: 2,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(KibuoTheme.radiusFeatured),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                tile,
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // A name: two lines at most (DIRECTION, « Quand ça
                      // ne tient pas »).
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: KibuoType.body
                            .weight(600)
                            .copyWith(fontSize: 18),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        status,
                        style: KibuoType.help
                            .weight(500)
                            .copyWith(color: statusColor),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              amount,
              style: KibuoType.bigAmount.copyWith(
                fontSize: 42,
                height: 48 / 42,
                color: amountColor,
                decoration: struck ? TextDecoration.lineThrough : null,
                decorationColor: amountColor,
                decorationThickness: 2,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0x0F0E1320),
                borderRadius: BorderRadius.circular(KibuoTheme.radiusPill),
              ),
              child: Text(
                chip,
                style: KibuoType.help.copyWith(color: KibuoColors.ink),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A sentence in a frame, with its icon (canvas OperationCarteBrouillon):
/// what the screen's state means.
class NoticeCard extends StatelessWidget {
  const NoticeCard({
    super.key,
    required this.icon,
    required this.text,
    this._background,
    this._ink,
    this.tile,
    this.iconInk,
    this.bold,
  });

  /// The part of [text] set in bold (« date de **12 jours** »).
  final String? bold;

  final IconData icon;
  final String text;
  final Color? _background;

  Color get background => _background ?? KibuoColors.surface;
  final Color? _ink;

  Color get ink => _ink ?? KibuoColors.inkSecondary;

  /// The icon in a 40 square of this colour (canvas SauvW2): a reminder
  /// rather than a state.
  final Color? tile;

  /// The icon's colour when it differs from the text's.
  final Color? iconInk;

  TextSpan _spans() {
    final bold = this.bold;
    final at = bold == null ? -1 : text.indexOf(bold);
    if (bold == null || at < 0) return TextSpan(text: text);
    return TextSpan(
      children: [
        TextSpan(text: text.substring(0, at)),
        TextSpan(text: bold, style: const TextStyle().weight(700)),
        TextSpan(text: text.substring(at + bold.length)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(KibuoTheme.radiusField),
      ),
      child: Row(
        children: [
          if (tile case final tile?)
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: tile,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, size: 20, color: iconInk ?? ink),
            )
          else
            Icon(icon, size: 20, color: iconInk ?? ink),
          const SizedBox(width: 12),
          Expanded(
            child: Text.rich(
              _spans(),
              style: KibuoType.body.copyWith(height: 20 / 14, color: ink),
            ),
          ),
        ],
      ),
    );
  }
}
