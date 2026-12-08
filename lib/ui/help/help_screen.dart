import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kibuo/app_version.dart';
import 'package:kibuo/domain/usage/usage_event.dart';
import 'package:kibuo/l10n/app_localizations.dart';
import 'package:kibuo/ui/help/help_figure.dart';
import 'package:kibuo/ui/help/help_topics.dart';
import 'package:kibuo/ui/kit/buttons.dart';
import 'package:kibuo/ui/kit/cards.dart';
import 'package:kibuo/ui/kit/haptics.dart';
import 'package:kibuo/ui/kit/toast.dart';
import 'package:kibuo/ui/more/plus_page.dart';
import 'package:kibuo/ui/theme/kibuo_colors.dart';
import 'package:kibuo/ui/theme/kibuo_icons.dart';
import 'package:kibuo/ui/theme/kibuo_theme.dart';
import 'package:kibuo/ui/usage/usage_measure.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens the screen an answer's link names.
typedef OpenHelpLink = Future<void> Function(HelpLink link);

/// Opens the phone's e-mail app on [mail]; false when there is none.
typedef WriteMail = Future<bool> Function(Uri mail);

/// What the phone says of itself, for the e-mail's last line.
class HelpPhone {
  const HelpPhone({this.android, this.maker, this.model});

  /// « 15 ».
  final String? android;

  /// « Xiaomi ».
  final String? maker;

  /// « M2007J20CG ».
  final String? model;
}

/// The e-mail's last line (PRODUCT: Aide et support, 7 December 2026):
/// kibuo's version, Android's and the phone's model, and nothing else.
String helpMailFooter(String version, HelpPhone phone) {
  final maker = phone.maker?.trim() ?? '';
  final model = phone.model?.trim() ?? '';
  // « Google Pixel 10 » rather than « Google Google Pixel 10 ».
  final device = model.toLowerCase().startsWith(maker.toLowerCase())
      ? model
      : '$maker $model'.trim();
  final android = phone.android?.trim() ?? '';
  return [
    'kibuo $version',
    if (android.isNotEmpty) 'Android $android',
    if (device.isNotEmpty) device,
  ].join(' · ');
}

/// The message kibuo prepares: to [to], the subject « kibuo », and an
/// empty body above [footer], the line the user sees and may erase.
Uri helpMail(String to, String footer) => Uri(
  scheme: 'mailto',
  path: to,
  // Spaces as %20: some e-mail apps show a « + » as it is.
  query:
      'subject=${Uri.encodeComponent('kibuo')}'
      '&body=${Uri.encodeComponent('\n\n—\n$footer')}',
);

const _device = MethodChannel('kibuo/device');

Future<HelpPhone> _readPhone() async {
  try {
    final info = await _device.invokeMapMethod<String, String>('phone');
    return HelpPhone(
      android: info?['android'],
      maker: info?['maker'],
      model: info?['model'],
    );
  } on Object {
    return const HelpPhone();
  }
}

Future<bool> _writeMail(Uri mail) async {
  try {
    return await launchUrl(mail);
  } on Object {
    return false;
  }
}

/// Plus › Aide et support (canvas AidePage; PRODUCT, 5 and 7 December
/// 2026): the five frequent questions, « Toutes les questions », then
/// « Nous écrire » by e-mail alone. No bottom bar, as À propos.
class HelpScreen extends StatelessWidget {
  const HelpScreen({
    super.key,
    required this.onLink,
    this.email = contactEmail,
    this.writeMail = _writeMail,
    this.readPhone = _readPhone,
  });

  final OpenHelpLink onLink;

  /// Where « Nous écrire » writes.
  final String email;
  final WriteMail writeMail;
  final Future<HelpPhone> Function() readPhone;

  Future<void> _write(BuildContext context) async {
    final phone = await readPhone();
    final opened = await writeMail(
      helpMail(email, helpMailFooter(appVersion, phone)),
    );
    if (opened || !context.mounted) return;
    showKibuoToast(context, AppLocalizations.of(context).helpNoMailApp(email));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.helpTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          SectionTitle(l.helpFrequent),
          _QuestionCard(
            topics: HelpTopic.frequent,
            onOpen: (topic) => openHelpAnswer(context, topic, onLink, email),
          ),
          ActionUnderCard(
            label: l.helpAll,
            color: KibuoColors.accent,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => HelpAllScreen(onLink: onLink, email: email),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SectionTitle(l.helpWrite),
          PlusCard(
            children: [
              PlusRow(
                icon: KibuoIcons.envelopeSimple,
                label: l.helpMail,
                detail: email,
                onTap: () => _write(context),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _Note(l.helpFootnote),
        ],
      ),
    );
  }
}

/// Counts the answer opened, by its number alone (PRODUCT, 7 December
/// 2026), then shows it.
Future<void> openHelpAnswer(
  BuildContext context,
  HelpTopic topic,
  OpenHelpLink onLink,
  String email,
) {
  usage.track(UsageEvent.helpAnswer(topic.number));
  if (topic.direct && topic.link != null) return onLink(topic.link!);
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          HelpAnswerScreen(topic: topic, onLink: onLink, email: email),
    ),
  );
}

/// Aide et support › Toutes les questions (canvas AideToutes): every
/// question under its theme, groups 20 apart.
class HelpAllScreen extends StatelessWidget {
  const HelpAllScreen({
    super.key,
    required this.onLink,
    this.email = contactEmail,
  });

  final OpenHelpLink onLink;
  final String email;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.helpAll)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          for (final (i, theme) in HelpTheme.values.indexed) ...[
            if (i > 0) const SizedBox(height: 20),
            SectionTitle(theme.title(l)),
            _QuestionCard(
              topics: [
                for (final t in HelpTopic.values)
                  if (t.theme == theme) t,
              ],
              onOpen: (topic) => openHelpAnswer(context, topic, onLink, email),
            ),
          ],
        ],
      ),
    );
  }
}

/// One answer, as a page (canvas AideA1, AideA2; A retained on 7 December
/// 2026): the question as its title, the answer in a white card, the link
/// to the right screen at its end, then where to write.
class HelpAnswerScreen extends StatelessWidget {
  const HelpAnswerScreen({
    super.key,
    required this.topic,
    required this.onLink,
    this.email = contactEmail,
  });

  final HelpTopic topic;
  final OpenHelpLink onLink;
  final String email;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final link = topic.link;
    final figure = topic.figure;
    final paragraph = KibuoType.body.copyWith(fontSize: 15, height: 22 / 15);
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              topic.question(l),
              style: KibuoType.screenTitle.copyWith(height: 28 / 22),
            ),
          ),
          const SizedBox(height: 14),
          Material(
            color: KibuoColors.surface,
            borderRadius: BorderRadius.circular(KibuoTheme.radiusCard),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, link == null ? 16 : 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, text) in topic.answer(l).indexed) ...[
                    if (i > 0) const SizedBox(height: 10),
                    Text(text, style: paragraph),
                    if (figure != null && figure.after == i) ...[
                      const SizedBox(height: 14),
                      Center(child: HelpFigureView(figure: figure)),
                      const SizedBox(height: 4),
                    ],
                  ],
                  if (link != null) ...[
                    const SizedBox(height: 6),
                    _AnswerLink(
                      label: link.label(l),
                      onTap: () => onLink(link),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          _Note(l.helpOther(email)),
        ],
      ),
    );
  }
}

/// A white card of questions, each a line that opens its answer.
class _QuestionCard extends StatelessWidget {
  const _QuestionCard({required this.topics, required this.onOpen});

  final List<HelpTopic> topics;
  final void Function(HelpTopic topic) onOpen;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Material(
      color: KibuoColors.surface,
      borderRadius: BorderRadius.circular(KibuoTheme.radiusCard),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (i, topic) in topics.indexed) ...[
            if (i > 0)
              Divider(
                height: 1,
                thickness: 1,
                indent: 14,
                endIndent: 14,
                color: KibuoColors.background,
              ),
            InkWell(
              onTap: () {
                Haptics.tap();
                onOpen(topic);
              },
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          topic.question(l),
                          style: KibuoType.rowLabel.copyWith(height: 20 / 15),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Icon(
                        KibuoIcons.caretRight,
                        size: 18,
                        color: KibuoColors.lineStrong,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// « Ouvrir les projets › »: the way to the right screen, at the end of
/// the answer. Its whole line, 44 high, answers the touch, and TalkBack
/// reads it as a button of its own.
class _AnswerLink extends StatelessWidget {
  const _AnswerLink({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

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
        constraints: const BoxConstraints(minHeight: KibuoTheme.heightTouch),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            '$label ›',
            style: KibuoType.buttonSmall.copyWith(color: KibuoColors.accent),
          ),
        ),
      ),
    ),
  );
}

/// The grey line under the page.
class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4),
    child: Text(text, style: KibuoType.caption.copyWith(height: 17 / 12)),
  );
}
