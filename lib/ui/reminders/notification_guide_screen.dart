import 'package:flutter/material.dart';
import 'package:kibuo/l10n/app_localizations.dart';
import 'package:kibuo/ui/kit/cards.dart';
import 'package:kibuo/ui/kit/haptics.dart';
import 'package:kibuo/ui/kit/icon_tile.dart';
import 'package:kibuo/ui/kit/toast.dart';
import 'package:kibuo/ui/reminders/notifier.dart';
import 'package:kibuo/ui/reminders/reminder_planner.dart';
import 'package:kibuo/ui/theme/kibuo_colors.dart';
import 'package:kibuo/ui/theme/kibuo_icons.dart';
import 'package:kibuo/ui/theme/kibuo_theme.dart';

/// Réglages › Rappels et alertes › « Les rappels n'arrivent pas ? », also
/// opened from Aide et support (canvas GuideA; PRODUCT, 7 and 8 December
/// 2026): one guide for every Android phone. What kibuo can read of this
/// phone, three steps with a button where Android has a screen for it,
/// then a test notification. The state is read again when kibuo comes
/// back from the phone's settings.
class NotificationGuideScreen extends StatefulWidget {
  const NotificationGuideScreen({
    super.key,
    required this.notifier,
    this.now = DateTime.now,
  });

  final Notifier notifier;
  final DateTime Function() now;

  @override
  State<NotificationGuideScreen> createState() =>
      _NotificationGuideScreenState();
}

class _NotificationGuideScreenState extends State<NotificationGuideScreen>
    with WidgetsBindingObserver {
  bool? _allowed;
  bool? _free;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _read();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _read();
  }

  Future<void> _read() async {
    final allowed = await widget.notifier.allowed();
    final free = await widget.notifier.batteryFree();
    if (!mounted) return;
    setState(() {
      _allowed = allowed;
      _free = free;
    });
  }

  /// One minute from now, the way the reminders come.
  Future<void> _test() async {
    final l = AppLocalizations.of(context);
    final notifier = widget.notifier;
    if (!await notifier.allowed() && !await notifier.ask()) {
      if (mounted) showKibuoToast(context, l.guideTestBlocked);
      await _read();
      return;
    }
    await notifier.test(
      Notice(
        id: testNoticeId,
        at: widget.now().add(const Duration(minutes: 1)),
        title: l.guideTestTitle,
        body: l.guideTestBody,
        payload: ReminderPlanner.homePayload,
      ),
    );
    if (mounted) showKibuoToast(context, l.guideTestPlanned);
    await _read();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final allowed = _allowed;
    final free = _free;
    return Scaffold(
      appBar: AppBar(title: Text(l.guideTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          _Grey(l.guideIntro),
          const SizedBox(height: 20),
          SectionTitle(l.guidePhone),
          _Card(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            child: Column(
              children: [
                _StateLine(
                  icon: KibuoIcons.bell,
                  label: l.guideNotifications,
                  state: allowed == null
                      ? null
                      : allowed
                      ? _State.ok(l.guideAllowed)
                      : _State.bad(l.guideBlocked),
                ),
                Divider(height: 1, thickness: 1, color: KibuoColors.background),
                _StateLine(
                  icon: KibuoIcons.batteryHigh,
                  label: l.guideBattery,
                  state: free == null
                      ? null
                      : free
                      ? _State.ok(l.guideBatteryFree)
                      : _State.warn(l.guideBatteryHeld),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SectionTitle(l.guideSteps),
          _Step(
            number: 1,
            title: l.guideStep1Title,
            text: l.guideStep1Text,
            done: allowed ?? false,
            doneLabel: l.guideDone,
            action: l.guideStep1Action,
            onAction: widget.notifier.openSettings,
          ),
          const SizedBox(height: 10),
          _Step(
            number: 2,
            title: l.guideStep2Title,
            text: l.guideStep2Text,
            done: free ?? false,
            doneLabel: l.guideDone,
            action: l.guideStep2Action,
            onAction: widget.notifier.openBatterySettings,
          ),
          const SizedBox(height: 10),
          // Its screen differs from one phone to the next: no button.
          _Step(
            number: 3,
            title: l.guideStep3Title,
            text: l.guideStep3Text,
            done: false,
            doneLabel: l.guideDone,
          ),
          const SizedBox(height: 20),
          SectionTitle(l.guideCheck),
          _WhiteButton(label: l.guideTest, onTap: _test),
          const SizedBox(height: 8),
          _Grey(l.guideTestNote),
        ],
      ),
    );
  }
}

/// A state of the phone, in green, amber or peach.
class _State {
  const _State(this.text, this.kind);

  const _State.ok(this.text) : kind = _Kind.ok;
  const _State.warn(this.text) : kind = _Kind.warn;
  const _State.bad(this.text) : kind = _Kind.bad;

  final String text;
  final _Kind kind;
}

enum _Kind { ok, warn, bad }

/// « Notifications · Autorisées »: a line of « Sur ce téléphone ».
class _StateLine extends StatelessWidget {
  const _StateLine({
    required this.icon,
    required this.label,
    required this.state,
  });

  final IconData icon;
  final String label;

  /// Null while it is read.
  final _State? state;

  @override
  Widget build(BuildContext context) {
    final state = this.state;
    final (color, mark) = switch (state?.kind) {
      _Kind.ok => (KibuoColors.accent, KibuoIcons.check),
      _Kind.warn => (KibuoColors.warningInk, KibuoIcons.warning),
      _Kind.bad => (KibuoColors.danger, KibuoIcons.warning),
      null => (KibuoColors.inkMuted, null),
    };
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Row(
        children: [
          IconTile(icon: icon),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: KibuoType.rowLabel)),
          if (state != null) ...[
            if (mark != null) Icon(mark, size: 16, color: color),
            const SizedBox(width: 4),
            Text(
              state.text,
              style: KibuoType.help.copyWith(color: color).weight(600),
            ),
          ],
        ],
      ),
    );
  }
}

/// One of the three steps: its number, or a tick once it is set, then
/// what to do and the button to the phone's screen.
class _Step extends StatelessWidget {
  const _Step({
    required this.number,
    required this.title,
    required this.text,
    required this.done,
    required this.doneLabel,
    this.action,
    this.onAction,
  });

  final int number;
  final String title;
  final String text;
  final bool done;
  final String doneLabel;
  final String? action;
  final Future<void> Function()? onAction;

  @override
  Widget build(BuildContext context) {
    final action = this.action;
    final onAction = this.onAction;
    return _Card(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: done ? KibuoColors.mint : KibuoColors.background,
                ),
                child: done
                    ? Icon(
                        KibuoIcons.check,
                        size: 16,
                        color: KibuoColors.onMint,
                      )
                    : Text('$number', style: KibuoType.rowLabel.weight(700)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: KibuoType.rowLabel
                          .copyWith(height: 20 / 15)
                          .weight(700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      text,
                      style: KibuoType.body.copyWith(
                        height: 20 / 14,
                        color: KibuoColors.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (done)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 40, top: 10),
              child: Row(
                children: [
                  Icon(KibuoIcons.check, size: 16, color: KibuoColors.accent),
                  const SizedBox(width: 4),
                  Text(
                    doneLabel,
                    style: KibuoType.help
                        .copyWith(color: KibuoColors.accent)
                        .weight(600),
                  ),
                ],
              ),
            )
          else if (action != null && onAction != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 40, top: 10),
              // Its own button for TalkBack, apart from the step's words.
              child: Semantics(
                container: true,
                button: true,
                child: Material(
                  color: KibuoColors.background,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      Haptics.tap();
                      onAction();
                    },
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: KibuoTheme.heightTouch,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                '$action ›',
                                style: KibuoType.buttonSmall.copyWith(
                                  color: KibuoColors.accent,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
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

/// A white card with the card corners.
class _Card extends StatelessWidget {
  const _Card({required this.child, required this.padding});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: KibuoColors.surface,
      borderRadius: BorderRadius.circular(KibuoTheme.radiusCard),
    ),
    child: child,
  );
}

/// « M'envoyer une notification d'essai »: white, the width of the page.
class _WhiteButton extends StatelessWidget {
  const _WhiteButton({required this.label, required this.onTap});

  final String label;
  final Future<void> Function() onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    child: Material(
      color: KibuoColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Haptics.tap();
          onTap();
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: KibuoType.buttonSmall,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// The grey sentence of the page.
class _Grey extends StatelessWidget {
  const _Grey(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4),
    child: Text(
      text,
      style: KibuoType.help.copyWith(color: KibuoColors.inkSecondary),
    ),
  );
}
