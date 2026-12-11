import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:kibuo/ui/kit/fitting.dart';
import 'package:kibuo/ui/kit/haptics.dart';
import 'package:kibuo/ui/theme/kibuo_colors.dart';
import 'package:kibuo/ui/theme/kibuo_theme.dart';

/// One ready amount: what it is, and what it means (« ce qui manque »).
class QuickAmount<T> {
  const QuickAmount({
    required this.value,
    required this.amount,
    required this.label,
  });

  final T value;
  final String amount;
  final String label;
}

/// Ready amounts side by side (canvas ProjetP1): the amount in bold, its
/// meaning under it; the chosen one in ink. Always three places wide, so
/// one or two keep the size of three.
class QuickAmounts<T> extends StatelessWidget {
  const QuickAmounts({
    super.key,
    required this.items,
    required this.selected,
    required this.onPick,
  });

  final List<QuickAmount<T>> items;
  final T? selected;
  final ValueChanged<T> onPick;

  static const _gap = 6.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      // When it does not fit (DIRECTION, « Quand ça ne tient pas »): side
      // by side, the amounts shrink together, the widest deciding, down
      // to 90 %, and the meanings take two lines, all at once; past that,
      // the chips go one under the other, in full width.
      final room = (box.maxWidth - _gap * 2) / 3 - _Chip.side * 2;
      var widest = 0.0;
      var sideBySide = true;
      for (final item in items) {
        final amount = TextSpan(text: item.amount);
        if (textWidth(context, amount, style: _Chip.amount, smallest: true) >
            room) {
          sideBySide = false;
        }
        widest = math.max(
          widest,
          textWidth(context, amount, style: _Chip.amount),
        );
      }
      Widget chip(int i, {TextScaler? amounts, int lines = 1}) => _Chip(
        item: items[i],
        on: items[i].value == selected,
        amounts: amounts,
        lines: lines,
        onTap: () {
          Haptics.tap();
          onPick(items[i].value);
        },
      );
      if (!sideBySide) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) const SizedBox(height: _gap),
              chip(i),
            ],
          ],
        );
      }
      final size = _Chip.amount.fontSize!;
      final amounts = TextScaler.linear(
        MediaQuery.textScalerOf(context).scale(size) /
            size *
            // A pixel to spare: a line just as wide as its room may wrap.
            math.min(1, (room - 1) / widest),
      );
      final lines =
          items.every(
            (item) => textHolds(
              context,
              TextSpan(text: item.label),
              room,
              style: _Chip.label,
            ),
          )
          ? 1
          : 2;
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < 3; i++) ...[
              if (i > 0) const SizedBox(width: _gap),
              Expanded(
                child: i < items.length
                    ? chip(i, amounts: amounts, lines: lines)
                    : const SizedBox.shrink(),
              ),
            ],
          ],
        ),
      );
    },
  );
}

class _Chip<T> extends StatelessWidget {
  const _Chip({
    required this.item,
    required this.on,
    required this.onTap,
    this.amounts,
    this.lines = 1,
  });

  final QuickAmount<T> item;
  final bool on;
  final VoidCallback onTap;

  /// Its amount's size, the same as its neighbours'; the phone's alone.
  final TextScaler? amounts;

  /// Its meaning's lines, the same as its neighbours'.
  final int lines;

  static const side = 10.0;

  static TextStyle get amount =>
      KibuoType.body.copyWith(fontSize: 15).weight(700);

  static TextStyle get label => KibuoType.caption.copyWith(fontSize: 11);

  @override
  Widget build(BuildContext context) => Semantics(
    selected: on,
    button: true,
    child: Material(
      color: on ? KibuoColors.ink : KibuoColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: side, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.amount,
                maxLines: 1,
                softWrap: false,
                textScaler: amounts,
                style: amount.copyWith(
                  color: on ? KibuoColors.surface : KibuoColors.ink,
                ),
              ),
              Text(
                item.label,
                maxLines: lines,
                overflow: TextOverflow.ellipsis,
                style: label.copyWith(
                  color: on ? KibuoColors.line : KibuoColors.inkSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
