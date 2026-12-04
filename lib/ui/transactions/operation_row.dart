import 'package:flutter/material.dart';
import 'package:kibuo/data/transaction_repository.dart';
import 'package:kibuo/domain/categories/default_categories.dart';
import 'package:kibuo/l10n/app_localizations.dart';
import 'package:kibuo/ui/kit/dashed_border.dart';
import 'package:kibuo/ui/money/fit_amount.dart';
import 'package:kibuo/ui/money/money_format.dart';
import 'package:kibuo/ui/theme/kibuo_colors.dart';
import 'package:kibuo/ui/theme/kibuo_theme.dart';
import 'package:kibuo/ui/transactions/entry_flow.dart';

/// A piece of text and where the searched words are in it, if anywhere.
typedef Marked = (String text, (int, int)? mark);

/// One operation in a list or in the search (canvas ListeOperations,
/// RechercheR2): white, 16 round, its 44 tile, the name and a second line,
/// then the amount. Searched words are marked in light green. An ignored
/// or planned one is dashed and grey, with its [tag] (canvas BrouillonA3).
class OperationRow extends StatelessWidget {
  const OperationRow({
    super.key,
    required this.t,
    required this.labels,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.amountMarked = false,
    this.tag,
    this.amount,
  });

  final TransactionInfo t;
  final OperationLabels labels;
  final Marked title;
  final Marked subtitle;
  final VoidCallback onTap;

  /// Said instead of its signed total, shorter when [short] (on an
  /// account's page, a transfer leaving or reaching it).
  final String Function(bool short)? amount;

  /// The searched amount is this one.
  final bool amountMarked;

  /// « Ignoré », « Prévu »: before the second line.
  final String? tag;

  @override
  Widget build(BuildContext context) {
    final muted = t.isIgnored || t.isPlanned;
    // A debt's operation (canvas OpDetteA4): the person as title, « Dette »
    // or « Créance » before the second line, a thin line of its colour.
    final owe = muted ? null : debtOweOf(labels.category?.key);
    final debtInk = owe == null
        ? null
        : owe
        ? KibuoColors.debtInk
        : KibuoColors.accent;
    final debtTint = owe == null
        ? null
        : owe
        ? KibuoColors.debtTint
        : KibuoColors.accentTintStrong;
    // Its note's first line: a note may follow (« Soldée sans paiement »).
    final person = t.note?.split('\n').first.trim();
    final l = AppLocalizations.of(context);
    final row = Material(
      color: KibuoColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: owe == null
            ? BorderSide.none
            : BorderSide(
                color: owe ? KibuoColors.debtEdge : KibuoColors.accentTintOpen,
              ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 14, 10),
            child: _RowBody(
              t: t,
              labels: labels,
              title: owe != null && person != null && person.isNotEmpty
                  ? (debtTitle(l, labels.category?.key, person), null)
                  : title,
              shortTitle: owe != null && person != null && person.isNotEmpty
                  ? debtTitle(l, labels.category?.key, person, short: true)
                  : null,
              subtitle: subtitle,
              amountMarked: amountMarked,
              amount: amount,
              tag: owe == null ? tag : (owe ? l.debtTagOwe : l.debtTagOwed),
              tagInk: debtInk,
              tagTint: debtTint,
              titleColor: t.isIgnored
                  ? KibuoColors.inkSecondary
                  : KibuoColors.ink,
              amountColor: t.isIgnored
                  ? KibuoColors.inkMuted
                  : t.isPlanned
                  ? KibuoColors.inkSecondary
                  : kindColors(t.kind).ink,
              muted: muted,
            ),
          ),
        ),
      ),
    );
    if (!muted) return row;
    return DashedBorder(radius: 16, color: KibuoColors.line, child: row);
  }
}

/// A draft in a list (canvas BrouillonA3): tinted by its type and dashed,
/// the amount in grey, then « Brouillon », « Ignorer » and « Valider ».
class DraftCard extends StatelessWidget {
  const DraftCard({
    super.key,
    required this.t,
    required this.labels,
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.onIgnore,
    required this.onValidate,
    this.amountMarked = false,
  });

  final TransactionInfo t;
  final OperationLabels labels;
  final Marked title;
  final Marked subtitle;
  final VoidCallback onTap;
  final VoidCallback onIgnore;
  final VoidCallback onValidate;
  final bool amountMarked;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final (:card, :dash) = draftColors(t.kind);
    final ink = kindColors(t.kind).ink;
    return DashedBorder(
      radius: 16,
      color: dash,
      child: Material(
        color: card,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 10, 14, 0),
                child: _RowBody(
                  t: t,
                  labels: labels,
                  title: title,
                  subtitle: subtitle,
                  amountMarked: amountMarked,
                  amountColor: KibuoColors.inkSecondary,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 9, 6),
              child: CustomPaint(
                painter: _DashedTop(dash),
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(left: 4),
                          child: Text(
                            l.draftLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: KibuoType.help
                                .weight(600)
                                .copyWith(color: ink),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      SizedBox(
                        height: KibuoTheme.heightTouch,
                        child: TextButton(
                          onPressed: onIgnore,
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            minimumSize: const Size(0, KibuoTheme.heightTouch),
                            foregroundColor: KibuoColors.inkSecondary,
                            textStyle: KibuoType.body.weight(600),
                          ),
                          child: Text(l.draftIgnore),
                        ),
                      ),
                      const SizedBox(width: 4),
                      SizedBox(
                        height: 40,
                        child: FilledButton(
                          onPressed: onValidate,
                          style: FilledButton.styleFrom(
                            backgroundColor: KibuoColors.mint,
                            foregroundColor: KibuoColors.onMint,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            minimumSize: const Size(0, 40),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            textStyle: KibuoType.body.weight(600),
                          ),
                          child: Text(l.draftValidate),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The dashed line above a draft's actions.
class _DashedTop extends CustomPainter {
  const _DashedTop(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += 6) {
      canvas.drawLine(Offset(x, 0.5), Offset(x + 3, 0.5), paint);
    }
  }

  @override
  bool shouldRepaint(_DashedTop old) => old.color != color;
}

/// The tile, the two lines and the amount of an operation's row.
class _RowBody extends StatelessWidget {
  const _RowBody({
    required this.t,
    required this.labels,
    required this.title,
    required this.subtitle,
    required this.amountMarked,
    required this.amountColor,
    this._titleColor,
    this.tag,
    this.tagInk,
    this.tagTint,
    this.shortTitle,
    this.muted = false,
    this.amount,
  });

  final String Function(bool short)? amount;

  /// Said shorter when [title] does not fit.
  final String? shortTitle;

  /// The tag's colours; grey without.
  final Color? tagInk;
  final Color? tagTint;

  final TransactionInfo t;
  final OperationLabels labels;
  final Marked title;
  final Marked subtitle;
  final bool amountMarked;
  final Color amountColor;
  final Color? _titleColor;

  Color get titleColor => _titleColor ?? KibuoColors.ink;
  final String? tag;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    // The grey line on two lines when it does not hold on one, flowing
    // under its tag; the name keeps one (DIRECTION, « Quand ça ne tient
    // pas »).
    final tag = this.tag;
    final second = _MarkedText(
      subtitle,
      KibuoType.help.copyWith(height: 1.2),
      markWeight: 600,
      lines: 2,
      lead: tag == null
          ? null
          : WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Padding(
                padding: const EdgeInsetsDirectional.only(end: 6),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: tagTint ?? KibuoColors.background,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    tag,
                    style: KibuoType.caption.copyWith(
                      color: tagInk,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      fontVariations: const [FontVariation.weight(600)],
                    ),
                  ),
                ),
              ),
            ),
    );
    return Row(
      children: [
        OperationTile(
          kind: t.kind,
          labels: labels,
          size: KibuoTheme.heightTouch,
          muted: muted,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (shortTitle case final short?)
                LayoutBuilder(
                  builder: (context, box) {
                    final style = DefaultTextStyle.of(context).style
                        .merge(KibuoType.rowLabel);
                    final fits =
                        (TextPainter(
                          text: TextSpan(text: title.$1, style: style),
                          textDirection: Directionality.of(context),
                          textScaler: MediaQuery.textScalerOf(context),
                          maxLines: 1,
                        )..layout()).width <=
                        box.maxWidth;
                    return _MarkedText(
                      fits ? title : (short, null),
                      KibuoType.rowLabel.copyWith(color: titleColor),
                      markWeight: 700,
                    );
                  },
                )
              else
                _MarkedText(
                  title,
                  KibuoType.rowLabel.copyWith(color: titleColor),
                  markWeight: 700,
                ),
              const SizedBox(height: 2),
              second,
            ],
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: amountMarked
              ? const EdgeInsets.symmetric(horizontal: 2)
              : EdgeInsets.zero,
          decoration: amountMarked
              ? BoxDecoration(
                  color: KibuoColors.accentTintStrong,
                  borderRadius: BorderRadius.circular(6),
                )
              : null,
          child: FitAmount(
            long: isLong(t.total.total),
            alignment: Alignment.centerRight,
            maxWidth: MediaQuery.sizeOf(context).width * 0.4,
            style: KibuoType.buttonSmall.copyWith(
              color: amountColor,
              decoration: t.isIgnored ? TextDecoration.lineThrough : null,
              decorationColor: amountColor,
            ),
            span: (short) => TextSpan(
              text:
                  amount?.call(short) ?? signedTotal(context, t, short: short),
            ),
          ),
        ),
      ],
    );
  }
}

class _MarkedText extends StatelessWidget {
  const _MarkedText(
    this.marked,
    this.style, {
    required this.markWeight,
    this.lines = 1,
    this.lead,
  });

  final Marked marked;
  final TextStyle style;
  final int markWeight;

  /// The most lines it takes, then « … ».
  final int lines;

  /// Before the words, on their first line: a tag (« Prévu »).
  final InlineSpan? lead;

  @override
  Widget build(BuildContext context) {
    final (text, mark) = marked;
    final lead = this.lead;
    if (mark == null) {
      if (lead == null) {
        return Text(
          text,
          maxLines: lines,
          overflow: TextOverflow.ellipsis,
          style: style,
        );
      }
      return Text.rich(
        TextSpan(
          children: [
            lead,
            TextSpan(text: text),
          ],
        ),
        maxLines: lines,
        overflow: TextOverflow.ellipsis,
        style: style,
      );
    }
    final (start, end) = mark;
    return Text.rich(
      TextSpan(
        children: [
          ?lead,
          TextSpan(text: text.substring(0, start)),
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: Container(
              decoration: BoxDecoration(
                color: KibuoColors.accentTintStrong,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                text.substring(start, end),
                style: style.copyWith(
                  color: KibuoColors.ink,
                  fontWeight: FontWeight.values[markWeight ~/ 100 - 1],
                  fontVariations: [FontVariation.weight(markWeight.toDouble())],
                ),
              ),
            ),
          ),
          TextSpan(text: text.substring(end)),
        ],
      ),
      maxLines: lines,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
  }
}

/// A debt's operation says what it did (owner, 23 November): « Emprunt à
/// Jean », « Remboursement à Jean », « Prêt à Jean », « Remboursement de
/// Jean »; [short] when space runs out.
String debtTitle(
  AppLocalizations l,
  String? key,
  String person, {
  bool short = false,
}) => switch (key) {
  'debtIn' => l.debtTitleBorrow(person),
  'debtOut' =>
    short ? l.debtTitleRepayToShort(person) : l.debtTitleRepayTo(person),
  'receivableOut' => l.debtTitleLend(person),
  'receivableIn' =>
    short ? l.debtTitleRepayFromShort(person) : l.debtTitleRepayFrom(person),
  _ => person,
};
