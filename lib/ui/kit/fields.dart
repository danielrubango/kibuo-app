import 'package:flutter/gestures.dart' show kDoubleTapTimeout;
import 'package:flutter/material.dart';
import 'package:kibuo/l10n/app_localizations.dart';
import 'package:kibuo/ui/kit/buttons.dart';
import 'package:kibuo/ui/kit/haptics.dart';
import 'package:kibuo/ui/theme/kibuo_colors.dart';
import 'package:kibuo/ui/theme/kibuo_icons.dart';
import 'package:kibuo/ui/theme/kibuo_theme.dart';

/// The label above a field.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key, this.action, this.onAction});

  final String text;

  /// A green link at the right (« Gérer »).
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final label = Text(
      text,
      style: KibuoType.sectionTitle.copyWith(color: KibuoColors.ink),
    );
    final action = this.action;
    if (action == null) {
      return Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 8),
        child: label,
      );
    }
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 4),
      child: Row(
        children: [
          Expanded(child: label),
          // Its own button for TalkBack, apart from the label.
          Semantics(
            container: true,
            button: true,
            child: InkWell(
              onTap: onAction,
              borderRadius: BorderRadius.circular(KibuoTheme.radiusPill),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 4, 4),
                child: Text(
                  action,
                  style: KibuoType.sectionTitle.copyWith(
                    color: KibuoColors.accent,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A text field: white, no border at rest, a green border while typing.
/// [secret] hides what is typed, with the eye to show it (canvas RestauC1).
class KibuoTextField extends StatefulWidget {
  const KibuoTextField({
    super.key,
    this.label,
    this.hint,
    this.controller,
    this.onChanged,
    this.error,
    this.autofocus = false,
    this.textCapitalization = TextCapitalization.sentences,
    this.onFocus,
    this.focusNode,
    this.lines = 1,
    this.secret = false,
    this.missing = false,
  });

  final bool secret;

  /// Required and left empty: outlined in red, nothing written (DIRECTION,
  /// « Bouton qui ne peut pas encore enregistrer »).
  final bool missing;

  /// More than one: a message, that grows to this many lines.
  final int lines;

  final String? label;
  final String? hint;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final String? error;
  final bool autofocus;
  final TextCapitalization textCapitalization;
  final FocusNode? focusNode;

  /// When the field takes the focus, whatever way: a screen closes Kibuo's
  /// keypad here, so the phone's keyboard never shows with it.
  final VoidCallback? onFocus;

  @override
  State<KibuoTextField> createState() => _KibuoTextFieldState();
}

class _KibuoTextFieldState extends State<KibuoTextField> {
  bool _shown = false;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(KibuoTheme.radiusTile),
      borderSide: width == 0
          ? BorderSide.none
          : BorderSide(color: color, width: width),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null) FieldLabel(widget.label!),
        Focus(
          canRequestFocus: false,
          skipTraversal: true,
          onFocusChange: (on) {
            if (on) widget.onFocus?.call();
          },
          child: TextField(
            controller: widget.controller,
            focusNode: widget.focusNode,
            minLines: widget.lines > 1 ? 3 : null,
            maxLines: widget.lines,
            onChanged: widget.onChanged,
            autofocus: widget.autofocus,
            textCapitalization: widget.textCapitalization,
            obscureText: widget.secret && !_shown,
            enableSuggestions: !widget.secret,
            autocorrect: !widget.secret,
            style: KibuoType.body.copyWith(fontSize: 16),
            decoration: InputDecoration(
              suffixIcon: widget.secret
                  ? IconButton(
                      tooltip: _shown
                          ? AppLocalizations.of(context).secretHide
                          : AppLocalizations.of(context).secretShow,
                      onPressed: () => setState(() => _shown = !_shown),
                      icon: Icon(
                        _shown ? KibuoIcons.eyeSlash : KibuoIcons.eye,
                        size: 20,
                        color: KibuoColors.inkSecondary,
                      ),
                    )
                  : null,
              hintText: widget.hint,
              hintStyle: KibuoType.body.copyWith(
                fontSize: 16,
                color: KibuoColors.inkMuted,
              ),
              filled: true,
              fillColor: KibuoColors.surface,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 15,
              ),
              border: border(KibuoColors.surface, 0),
              enabledBorder: widget.error == null && !widget.missing
                  ? border(KibuoColors.surface, 0)
                  : border(KibuoColors.danger, 2),
              focusedBorder: border(
                widget.error == null && !widget.missing
                    ? KibuoColors.accent
                    : KibuoColors.danger,
                2,
              ),
            ),
          ),
        ),
        if (widget.error != null) _ErrorLine(widget.error!),
      ],
    );
  }
}

class _ErrorLine extends StatelessWidget {
  const _ErrorLine(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
      child: Text(
        text,
        style: KibuoType.help.copyWith(color: KibuoColors.danger),
      ),
    );
  }
}

/// The grey pill that names a currency. With [onTap] it shows ˅ and lets the
/// user change it.
class CurrencyPill extends StatelessWidget {
  const CurrencyPill({
    super.key,
    required this.text,
    this.onTap,
    this._background,
    this._foreground,
  });

  final String text;
  final VoidCallback? onTap;
  final Color? _background;

  Color get background => _background ?? KibuoColors.background;
  final Color? _foreground;

  Color get foreground => _foreground ?? KibuoColors.inkSecondary;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(KibuoTheme.radiusPill),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 36,
          padding: EdgeInsets.only(left: 12, right: onTap == null ? 12 : 8),
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                text,
                style: KibuoType.itemName.copyWith(
                  fontWeight: FontWeight.w700,
                  fontVariations: const [FontVariation.weight(700)],
                  color: foreground,
                ),
              ),
              if (onTap != null) ...[
                const SizedBox(width: 4),
                Icon(KibuoIcons.caretDown, size: 16, color: foreground),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A value typed on the Kibuo keypad (an amount, a rate): the optional
/// [prefix] in grey, the value on the left with the green caret, and the
/// currency in a pill on the right.
class ValueField extends StatelessWidget {
  const ValueField({
    super.key,
    required this.value,
    this.label,
    this.prefix,
    this.placeholder = '0',
    this.unit,
    this.onUnitTap,
    this.focused = true,
    this.onTap,
    this.error,
    this.note,
    this._fill,
    this.missing = false,
    this.selected = false,
    this.onSelect,
  });

  /// Required and left empty: outlined in red, nothing written.
  final bool missing;

  /// The amount the keypad opened on, on a pale green ground, without the
  /// caret: the first key replaces it (DIRECTION « Champs »).
  final bool selected;

  /// A double touch or a long press: the whole amount selected again.
  final VoidCallback? onSelect;

  final String value;
  final String? label;
  final String? prefix;

  /// The field's background: grey inside a white card.
  final Color? _fill;

  Color get fill => _fill ?? KibuoColors.surface;
  final String placeholder;
  final String? unit;
  final VoidCallback? onUnitTap;
  final bool focused;
  final VoidCallback? onTap;
  final String? error;

  /// A grey line under the field.
  final String? note;

  @override
  Widget build(BuildContext context) {
    final borderColor = error != null || missing
        ? KibuoColors.danger
        : focused
        ? KibuoColors.accent
        : fill;
    final empty = value.isEmpty;
    // The label is part of the field: touching it opens the keypad too.
    return SelectTaps(
      onTap: onTap,
      onSelect: onSelect,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (label != null) FieldLabel(label!),
          AnimatedContainer(
            duration: missingFade(context),
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(minHeight: 60),
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(KibuoTheme.radiusField),
              border: Border.all(color: borderColor, width: 2),
            ),
            child: Row(
              children: [
                if (prefix != null) ...[
                  Text(
                    prefix!,
                    style: KibuoType.body.copyWith(
                      fontSize: 16,
                      color: KibuoColors.inkSecondary,
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                // The value and its caret hug the left; the pill the right.
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: SelectedValue(
                            selected: selected && !empty,
                            child: Text(
                              empty ? placeholder : value,
                              maxLines: 1,
                              style: KibuoType.enteredValue.copyWith(
                                color: empty ? KibuoColors.inkMuted : null,
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (focused && !(selected && !empty))
                        const BlinkingCaret(),
                    ],
                  ),
                ),
                if (unit != null) ...[
                  const SizedBox(width: 8),
                  CurrencyPill(text: unit!, onTap: onUnitTap),
                ],
              ],
            ),
          ),
          if (error != null)
            _ErrorLine(error!)
          else if (note != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
              child: Text(note!, style: KibuoType.caption),
            ),
        ],
      ),
    );
  }
}

/// The big amount of a new expense or income: tinted by its meaning, the
/// currency pill on the right, and what it does to the account underneath.
class OperationAmountField extends StatelessWidget {
  const OperationAmountField({
    super.key,
    required this.value,
    required this.unit,
    required this.footLabel,
    required this.footValue,
    this.income = false,
    this.onUnitTap,
    this.focused = true,
    this.missing = false,
    this.selected = false,
  });

  /// No amount yet when saving: outlined in red.
  final bool missing;

  /// The amount the keypad opened on, shown selected (as [ValueField]).
  final bool selected;

  final String value;
  final String unit;
  final String footLabel;
  final String footValue;
  final bool income;
  final VoidCallback? onUnitTap;
  final bool focused;

  @override
  Widget build(BuildContext context) {
    final tint = income ? KibuoColors.accentTint : KibuoColors.debtTint;
    final line = income ? KibuoColors.accentTintStrong : KibuoColors.debtEdge;
    final ink = income ? KibuoColors.accent : KibuoColors.debtInk;
    return AnimatedContainer(
      duration: missingFade(context),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(KibuoTheme.radiusCard),
        border: missing
            ? Border.all(color: KibuoColors.danger, width: 2)
            : Border.all(color: line, width: 1.5),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: SelectedValue(
                          selected: selected && value.isNotEmpty,
                          child: Text(
                            value.isEmpty ? '0' : value,
                            style: KibuoType.bigAmount.copyWith(
                              color: value.isEmpty
                                  ? KibuoColors.inkMuted
                                  : null,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (focused && !(selected && value.isNotEmpty))
                      const BlinkingCaret(height: 30),
                  ],
                ),
              ),
              CurrencyPill(
                text: unit,
                onTap: onUnitTap,
                background: line,
                foreground: ink,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Divider(height: 1, color: line),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: Text(footLabel, style: KibuoType.body)),
              Text(
                footValue,
                style: KibuoType.buttonSmall.copyWith(fontSize: 14),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A touch, and a second touch soon after or a long press for [onSelect]:
/// the first touch is never held back, unlike a double tap listened to by
/// Flutter, which would delay every touch (and the currency pill's).
class SelectTaps extends StatefulWidget {
  const SelectTaps({super.key, required this.child, this.onTap, this.onSelect});

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onSelect;

  @override
  State<SelectTaps> createState() => _SelectTapsState();
}

class _SelectTapsState extends State<SelectTaps> {
  DateTime? _last;

  void _tap() {
    final now = DateTime.now();
    final last = _last;
    _last = now;
    final select = widget.onSelect;
    if (select != null &&
        last != null &&
        now.difference(last) < kDoubleTapTimeout) {
      _last = null;
      select();
      return;
    }
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: widget.onTap == null && widget.onSelect == null ? null : _tap,
    onLongPress: widget.onSelect,
    child: widget.child,
  );
}

/// A value shown selected, like a selected text: a pale green ground
/// behind it.
class SelectedValue extends StatelessWidget {
  const SelectedValue({super.key, required this.selected, required this.child});

  final bool selected;
  final Widget child;

  @override
  Widget build(BuildContext context) => selected
      ? DecoratedBox(
          decoration: BoxDecoration(
            color: KibuoColors.accentTintStrong,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: child,
          ),
        )
      : child;
}

/// The green caret of a field typed on the Kibuo keypad. It blinks for a few
/// seconds after the field appears or changes, then stays on; it never
/// blinks when the phone asks for fewer animations.
class BlinkingCaret extends StatefulWidget {
  const BlinkingCaret({super.key, this.height = 26});

  final double height;

  static const blinkFor = Duration(seconds: 8);

  @override
  State<BlinkingCaret> createState() => _BlinkingCaretState();
}

class _BlinkingCaretState extends State<BlinkingCaret>
    with SingleTickerProviderStateMixin {
  late final _blink = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _restart();
  }

  @override
  void didUpdateWidget(BlinkingCaret old) {
    super.didUpdateWidget(old);
    _restart();
  }

  void _restart() {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _blink.value = 0;
      return;
    }
    final times = BlinkingCaret.blinkFor.inMilliseconds ~/ 1000;
    _blink
      ..value = 0
      ..repeat(count: times).whenCompleteOrCancel(() {
        if (mounted) _blink.value = 0;
      });
  }

  @override
  void dispose() {
    _blink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _blink,
      builder: (context, _) => Opacity(
        opacity: _blink.value < 0.5 ? 1 : 0,
        child: Container(
          width: 2,
          height: widget.height,
          margin: const EdgeInsets.only(left: 4),
          color: KibuoColors.accent,
        ),
      ),
    );
  }
}

/// Under the amount when an account would go below its floor (canvas
/// DecouvertSaisieA): the alert in red, « Autoriser » in green on the right,
/// on the card's inner edges.
class RefusalLine extends StatelessWidget {
  const RefusalLine({
    super.key,
    required this.text,
    this.action,
    this.onAction,
  });

  final String text;

  /// « Autoriser »; none when there is nothing to offer.
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    // A refusal is felt (owner, 23 November).
    return RefuseOnAppear(
      child: Padding(
        padding: const EdgeInsets.only(left: 16),
        child: Row(
          children: [
            Icon(KibuoIcons.warning, size: 18, color: KibuoColors.danger),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: KibuoType.body.copyWith(
                  fontSize: 14,
                  color: KibuoColors.danger,
                ),
              ),
            ),
            if (action case final label?)
              TextAction(label: label, onPressed: onAction)
            else
              const SizedBox(height: KibuoTheme.heightTouch),
          ],
        ),
      ),
    );
  }
}

/// A date to touch: the calendar, the date, ›.
class DateField extends StatelessWidget {
  const DateField({super.key, required this.text, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: KibuoColors.surface,
      borderRadius: BorderRadius.circular(KibuoTheme.radiusTile),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: KibuoTheme.heightField,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Icon(
                  KibuoIcons.calendarBlank,
                  size: 20,
                  color: KibuoColors.inkSecondary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    text,
                    style: KibuoType.body.copyWith(fontSize: 16),
                  ),
                ),
                Icon(
                  KibuoIcons.caretRight,
                  size: 16,
                  color: KibuoColors.inkMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// How long the red of a missing field takes to appear: soft, not abrupt
/// (owner, 25 November 2026); at once when the phone asks for fewer
/// animations.
Duration missingFade(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : const Duration(milliseconds: 280);

/// A required line of a card (Compte, Catégorie…) left empty when saving:
/// underlined in red, nothing written (DIRECTION, « Bouton qui ne peut pas
/// encore enregistrer », 25 November 2026). The line grows from the middle
/// as it fades in.
class MissingUnderline extends StatelessWidget {
  const MissingUnderline({
    super.key,
    required this.missing,
    required this.child,
    this.inset = 0,
  });

  final bool missing;
  final Widget child;

  /// Kept clear at each end, to line up with a divider that stops short.
  final double inset;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: missing ? 1 : 0),
    duration: missingFade(context),
    curve: Curves.easeOutCubic,
    child: child,
    builder: (context, shown, child) => CustomPaint(
      foregroundPainter: shown == 0 ? null : _Underline(shown, inset),
      child: child,
    ),
  );
}

class _Underline extends CustomPainter {
  const _Underline(this.shown, this.inset);

  final double shown;
  final double inset;

  @override
  void paint(Canvas canvas, Size size) {
    final half = (size.width - 2 * inset) * shown / 2;
    final middle = size.width / 2;
    canvas.drawLine(
      Offset(middle - half, size.height - 1),
      Offset(middle + half, size.height - 1),
      Paint()
        ..color = KibuoColors.danger.withValues(alpha: shown)
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_Underline old) =>
      old.shown != shown || old.inset != inset;
}

/// Saving with a field missing: the refusal is felt, and the page scrolls
/// to the first missing field, whose [key] is given.
void showMissing(GlobalKey key) {
  Haptics.refuse();
  final context = key.currentContext;
  if (context == null) return;
  Scrollable.ensureVisible(
    context,
    duration: const Duration(milliseconds: 250),
    alignment: 0.3,
    alignmentPolicy: ScrollPositionAlignmentPolicy.explicit,
  );
}
