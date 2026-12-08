import 'package:flutter/material.dart';
import 'package:kibuo/data/hint_store.dart';
import 'package:kibuo/data/reminder_store.dart';
import 'package:kibuo/l10n/app_localizations.dart';
import 'package:kibuo/ui/kit/buttons.dart';
import 'package:kibuo/ui/kit/cards.dart';
import 'package:kibuo/ui/kit/choice_sheet.dart';
import 'package:kibuo/ui/kit/group_title.dart';
import 'package:kibuo/ui/kit/haptics.dart';
import 'package:kibuo/ui/kit/sheet.dart';
import 'package:kibuo/ui/reminders/notification_guide_screen.dart';
import 'package:kibuo/ui/reminders/notifier.dart';
import 'package:kibuo/ui/theme/kibuo_colors.dart';
import 'package:kibuo/ui/theme/kibuo_icons.dart';
import 'package:kibuo/ui/theme/kibuo_theme.dart';

/// « 20:00 »: a time of day in minutes after midnight.
String timeOfDayText(int minute) =>
    '${(minute ~/ 60).toString().padLeft(2, '0')}:'
    '${(minute % 60).toString().padLeft(2, '0')}';

/// Plus › « Rappels et alertes » (canvas Rappels): for now, « Noter mes
/// opérations » and its time. Android's leave is asked at the first switch
/// turned on, never at start (PRODUCT: Rappels).
class RemindersScreen extends StatefulWidget {
  const RemindersScreen({
    super.key,
    required this.store,
    required this.notifier,
    required this.onChanged,
    this.hints,
  });

  final ReminderStore store;
  final Notifier notifier;

  /// Whether the card offering the notifications guide was shown; without
  /// it, no card.
  final HintStore? hints;

  /// The reminders are scheduled again.
  final Future<void> Function() onChanged;

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen>
    with WidgetsBindingObserver {
  bool? _on;
  int _minute = ReminderStore.defaultEntryMinute;
  bool _dueOn = false;
  bool _at80 = true;
  bool _at100 = true;
  int _dueDays = ReminderStore.defaultDueDays;
  bool _blocked = false;

  /// The guide's card, shown once, right after a reminder is turned on
  /// (PRODUCT, 7 December 2026), under that reminder's card: « entry » or
  /// « due ».
  String? _guideUnder;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Back from Android's settings: the leave may have changed.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    final on = await widget.store.entryOn();
    final minute = await widget.store.entryMinute();
    final allowed = await widget.notifier.allowed();
    final dueOn = await widget.store.dueOn();
    final dueDays = await widget.store.dueDays();
    final at80 = await widget.store.budgetAt80();
    final at100 = await widget.store.budgetAt100();
    if (!mounted) return;
    setState(() {
      _on = on && allowed;
      _minute = minute;
      // On by default, but only once Android allows it.
      _dueOn = dueOn && allowed;
      _dueDays = dueDays;
      _at80 = at80;
      _at100 = at100;
      _blocked = _blocked && !allowed;
    });
  }

  Future<void> _switch(bool on) async {
    if (on && !await widget.notifier.allowed()) {
      final yes = await widget.notifier.ask();
      if (!yes) {
        if (mounted) setState(() => _blocked = true);
        return;
      }
    }
    await widget.store.setEntryOn(on);
    if (mounted) {
      setState(() {
        _on = on;
        _blocked = false;
      });
    }
    if (on) await _offerGuide('entry');
    await widget.onChanged();
  }

  Future<void> _switchDue(bool on) async {
    if (on && !await widget.notifier.allowed()) {
      final yes = await widget.notifier.ask();
      if (!yes) {
        if (mounted) setState(() => _blocked = true);
        return;
      }
    }
    await widget.store.setDueOn(on);
    if (on) await _offerGuide('due');
    if (mounted) {
      setState(() {
        _dueOn = on;
        _blocked = false;
      });
    }
    await widget.onChanged();
  }

  Future<void> _pickDelay() async {
    final l = AppLocalizations.of(context);
    final picked = await showChoiceSheet<int>(
      context,
      title: l.remindersDelay,
      selected: _dueDays,
      options: [
        for (final days in ReminderStore.dueChoices) (days, l.daysBefore(days)),
      ],
    );
    if (picked == null || picked == _dueDays) return;
    await widget.store.setDueDays(picked);
    if (mounted) setState(() => _dueDays = picked);
    await widget.onChanged();
  }

  Future<void> _pickTime() async {
    final l = AppLocalizations.of(context);
    final picked = await showKibuoSheet<int>(
      context,
      title: l.remindersTimeTitle,
      builder: (context) => _TimePicker(minute: _minute),
    );
    if (picked == null || picked == _minute) return;
    await widget.store.setEntryMinute(picked);
    if (mounted) setState(() => _minute = picked);
    await widget.onChanged();
  }

  /// The first reminder turned on: the card, this once.
  Future<void> _offerGuide(String under) async {
    final hints = widget.hints;
    if (hints == null || await hints.notificationGuideShown()) return;
    await hints.notificationGuideDone();
    if (mounted) setState(() => _guideUnder = under);
  }

  /// « Les rappels n'arrivent pas ? », or the card's link.
  Future<void> _openGuide() async {
    _closeGuide();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NotificationGuideScreen(notifier: widget.notifier),
      ),
    );
  }

  void _closeGuide() {
    if (mounted) setState(() => _guideUnder = null);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final on = _on;
    final card = _GuideCard(onOpen: _openGuide, onClose: _closeGuide);
    return Scaffold(
      appBar: AppBar(title: Text(l.remindersTitle)),
      body: on == null
          ? const SizedBox.shrink()
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              children: [
                const SizedBox(height: GroupTitle.before),
                GroupTitle(title: l.remindersEntryGroup),
                SettingsCard(
                  children: [
                    SettingsSwitch(
                      label: l.remindersEntry,
                      help: _blocked
                          ? l.remindersBlocked
                          : on
                          ? l.remindersEntryHelp(timeOfDayText(_minute))
                          : l.remindersEntryOffHelp,
                      value: on,
                      onChanged: _switch,
                    ),
                    if (on)
                      SettingsRow(
                        label: l.remindersTime,
                        value: timeOfDayText(_minute),
                        onTap: _pickTime,
                      ),
                  ],
                ),
                if (_guideUnder == 'entry') ...[
                  const SizedBox(height: 14),
                  card,
                ],
                // 14 from the card to the next title's words, as drawn;
                // otherwise the groups' 20.
                SizedBox(
                  height: _guideUnder == 'entry'
                      ? 14 - GroupTitle.inner
                      : GroupTitle.before,
                ),
                GroupTitle(title: l.remindersDueGroup),
                SettingsCard(
                  children: [
                    SettingsSwitch(
                      label: l.remindersDue,
                      help: _dueOn
                          ? l.remindersDueHelp(_dueDays)
                          : l.remindersDueOffHelp,
                      value: _dueOn,
                      onChanged: _switchDue,
                    ),
                    if (_dueOn)
                      SettingsRow(
                        label: l.remindersDelay,
                        value: l.daysBefore(_dueDays),
                        onTap: _pickDelay,
                      ),
                  ],
                ),
                if (_guideUnder == 'due') ...[
                  const SizedBox(height: 14),
                  card,
                  const SizedBox(height: 6),
                ],
                const SizedBox(height: 8),
                HelpText(l.remindersRuleNote),
                // Messages in kibuo, not notifications: no leave to ask.
                const SizedBox(height: GroupTitle.before),
                GroupTitle(title: l.remindersBudgetGroup),
                SettingsCard(
                  children: [
                    SettingsSwitch(
                      label: l.remindersAt80,
                      help: l.remindersBudgetHelp,
                      value: _at80,
                      onChanged: (on) async {
                        await widget.store.setBudgetAt80(on);
                        if (mounted) setState(() => _at80 = on);
                      },
                    ),
                    SettingsSwitch(
                      label: l.remindersAt100,
                      help: l.remindersBudgetHelp,
                      value: _at100,
                      onChanged: (on) async {
                        await widget.store.setBudgetAt100(on);
                        if (mounted) setState(() => _at100 = on);
                      },
                    ),
                  ],
                ),
                if (_blocked) ...[
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextAction(
                      label: l.remindersOpenSettings,
                      onPressed: widget.notifier.openSettings,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextAction(
                    label: '${l.remindersGuideLink} ›',
                    onPressed: _openGuide,
                  ),
                ),
              ],
            ),
    );
  }
}

/// Shown once, right after a first reminder is turned on (canvas
/// GuideEntree, measured: 12 above and under, 14 at the sides, the link 6
/// under the words, ✕ in the corner): some phones hold the reminders back;
/// the guide, or ✕. The link's touch zone runs to the card's foot and the
/// ✕'s fills the corner, without moving what is drawn.
class _GuideCard extends StatelessWidget {
  const _GuideCard({required this.onOpen, required this.onClose});

  final Future<void> Function() onOpen;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Material(
      color: KibuoColors.warningTint,
      borderRadius: BorderRadius.circular(KibuoTheme.radiusCard),
      clipBehavior: Clip.antiAlias,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The 16 of the mark, its middle on the first line's.
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(14, 13, 10, 0),
            child: Icon(
              KibuoIcons.warning,
              size: 16,
              color: KibuoColors.warningInk,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 12),
                Text(
                  l.remindersGuideCard,
                  style: KibuoType.body.copyWith(height: 20 / 14),
                ),
                // Its own button for TalkBack, not a tap of the whole card.
                Semantics(
                  container: true,
                  button: true,
                  child: InkWell(
                    onTap: () {
                      Haptics.tap();
                      onOpen();
                    },
                    child: Padding(
                      padding: const EdgeInsets.only(top: 6, bottom: 12),
                      child: Text(
                        '${l.remindersGuideCardLink} ›',
                        style: KibuoType.body
                            .copyWith(color: KibuoColors.accent)
                            .weight(700),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // ✕ 12 from the top and 14 from the side.
          Semantics(
            button: true,
            label: MaterialLocalizations.of(context).closeButtonTooltip,
            child: InkWell(
              onTap: onClose,
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(10, 12, 14, 14),
                child: Icon(
                  KibuoIcons.x,
                  size: 18,
                  color: KibuoColors.inkSecondary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A wheel of times, every quarter of an hour, then « Enregistrer ».
class _TimePicker extends StatefulWidget {
  const _TimePicker({required this.minute});

  final int minute;

  @override
  State<_TimePicker> createState() => _TimePickerState();
}

class _TimePickerState extends State<_TimePicker> {
  static const _row = 44.0;
  static const _step = 15;
  late int _index = widget.minute ~/ _step;
  late final _wheel = FixedExtentScrollController(initialItem: _index);

  @override
  void dispose() {
    _wheel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 5 * _row,
          decoration: BoxDecoration(
            color: KibuoColors.surface,
            borderRadius: BorderRadius.circular(KibuoTheme.radiusCard),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              Positioned(
                left: 12,
                right: 12,
                top: 2 * _row,
                height: _row,
                child: Container(
                  decoration: BoxDecoration(
                    color: KibuoColors.background,
                    borderRadius: BorderRadius.circular(KibuoTheme.radiusPill),
                  ),
                ),
              ),
              ListWheelScrollView.useDelegate(
                controller: _wheel,
                itemExtent: _row,
                physics: const FixedExtentScrollPhysics(),
                onSelectedItemChanged: (i) => setState(() => _index = i),
                childDelegate: ListWheelChildBuilderDelegate(
                  childCount: 24 * 60 ~/ _step,
                  builder: (context, i) => Center(
                    child: Text(
                      timeOfDayText(i * _step),
                      style: i == _index
                          ? KibuoType.body.copyWith(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              fontVariations: const [FontVariation.weight(700)],
                            )
                          : KibuoType.body.copyWith(
                              fontSize: 17,
                              color: KibuoColors.inkSecondary,
                            ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        KibuoButton(
          label: l.remindersTimeSave,
          onPressed: () => Navigator.of(context).pop(_index * _step),
        ),
      ],
    );
  }
}
