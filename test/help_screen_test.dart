import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kibuo/app_version.dart';
import 'package:kibuo/domain/usage/usage_event.dart';
import 'package:kibuo/l10n/app_localizations.dart';
import 'package:kibuo/ui/app_language.dart';
import 'package:kibuo/ui/help/help_screen.dart';
import 'package:kibuo/ui/help/help_topics.dart';
import 'package:kibuo/ui/theme/kibuo_theme.dart';

/// Aide et support (PRODUCT, 5 and 7 December 2026): a question leads to
/// its answer and the answer to the right screen; the e-mail carries one
/// line about the phone and nothing else; an opened answer is counted by
/// its number alone.
void main() {
  // An answer's animation loops and never settles: a few frames instead.
  Future<void> frames(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> start(
    WidgetTester tester, {
    OpenHelpLink? onLink,
    WriteMail? writeMail,
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: KibuoTheme.light(),
        locale: const Locale('fr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: appLanguages,
        home: HelpScreen(
          onLink: onLink ?? (_) async {},
          writeMail: writeMail ?? (_) async => true,
          readPhone: () async => const HelpPhone(
            android: '15',
            maker: 'Xiaomi',
            model: 'M2007J20CG',
          ),
        ),
      ),
    );
    await frames(tester);
  }

  testWidgets('a question opens its answer, and its link the right screen', (
    tester,
  ) async {
    final opened = <HelpLink>[];
    await start(tester, onLink: (link) async => opened.add(link));

    await tester.tap(
      find.text('Comment mettre de l’argent de côté pour un projet ?'),
    );
    await frames(tester);
    // The answer's page: the question as its title, then where to go.
    expect(find.byType(HelpAnswerScreen), findsOneWidget);
    expect(
      find.text('Comment mettre de l’argent de côté pour un projet ?'),
      findsOneWidget,
    );
    // Under the answer's picture: brought into view first.
    await tester.ensureVisible(find.text('Ouvrir les projets ›'));
    await frames(tester);
    await tester.tap(find.text('Ouvrir les projets ›'));
    await frames(tester);
    expect(opened, [HelpLink.projects]);

    // Back, then the same through « Toutes les questions ».
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await frames(tester);
    await tester.tap(find.text('Toutes les questions'));
    await frames(tester);
    await tester.scrollUntilVisible(
      find.text('Comment changer un taux de change ?'),
      200,
    );
    await tester.tap(find.text('Comment changer un taux de change ?'));
    await frames(tester);
    // Under the answer's picture: brought into view first.
    await tester.ensureVisible(find.text('Ouvrir les devises ›'));
    await frames(tester);
    await tester.tap(find.text('Ouvrir les devises ›'));
    await frames(tester);
    expect(opened, [HelpLink.projects, HelpLink.currencies]);
  });

  testWidgets('the e-mail carries the phone in one line, nothing else', (
    tester,
  ) async {
    final mails = <Uri>[];
    await start(
      tester,
      writeMail: (mail) async {
        mails.add(mail);
        return true;
      },
    );
    await tester.tap(find.text('E-mail'));
    await frames(tester);

    final mail = mails.single;
    expect(mail.scheme, 'mailto');
    expect(mail.path, contactEmail);
    expect(mail.queryParameters.keys, unorderedEquals(['subject', 'body']));
    expect(mail.queryParameters['subject'], 'kibuo');
    expect(
      mail.queryParameters['body'],
      '\n\n—\nkibuo $appVersion · Android 15 · Xiaomi M2007J20CG',
    );
  });

  test('an opened answer is counted by its number alone', () {
    final event = UsageEvent.helpAnswer(HelpTopic.project.number);
    expect(event.properties, {'answer': HelpTopic.project.number});
    expect(usageEventAllowed(event.name, event.properties), isTrue);
    // Never the question's words.
    expect(
      usageEventAllowed('help_answer_opened', {
        'answer': 'Comment mettre de l’argent de côté pour un projet ?',
      }),
      isFalse,
    );
  });
}
