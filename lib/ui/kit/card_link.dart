import 'package:flutter/material.dart';
import 'package:kibuo/ui/kit/haptics.dart';
import 'package:kibuo/ui/theme/kibuo_colors.dart';
import 'package:kibuo/ui/theme/kibuo_theme.dart';

/// A green link in a card (« Mettre de côté › », « Ouvrir les projets › »,
/// « Voir comment régler › »). Always a button of its own: TalkBack reads
/// it apart from the card's words, and a touch finds it (retro of
/// 9 December 2026). Its look stays its board's: by default 13 bold at the
/// end of a card's last line, its touch area around the words without
/// pushing the card's bottom margin.
class CardLink extends StatelessWidget {
  const CardLink({
    super.key,
    required this.label,
    required this.onTap,
    this.style,
    this.padding = const EdgeInsets.symmetric(vertical: 4),
    this.minHeight = 0,
  });

  final String label;
  final VoidCallback onTap;

  /// The words' size and weight, always in green; 13 bold when null.
  final TextStyle? style;

  /// Around the words, inside the touch area.
  final EdgeInsetsGeometry padding;

  /// The touch area's least height; the words sit in its middle.
  final double minHeight;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    child: InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () {
        Haptics.tap();
        onTap();
      },
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: minHeight),
        child: Padding(
          padding: padding,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              '$label ›',
              style:
                  (style ??
                          KibuoType.caption.copyWith(fontSize: 13).weight(700))
                      .copyWith(color: KibuoColors.accent),
            ),
          ),
        ),
      ),
    ),
  );
}
