import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kibuo/data/database.dart';
import 'package:kibuo/data/hint_store.dart';
import 'package:kibuo/data/reminder_store.dart';
import 'package:kibuo/l10n/app_localizations.dart';
import 'package:kibuo/ui/app_language.dart';
import 'package:kibuo/ui/reminders/notifier.dart';
import 'package:kibuo/ui/reminders/reminders_screen.dart';
import 'package:kibuo/ui/theme/kibuo_theme.dart';

import 'reminders_test.dart' show FakeNotifier;

/// The notifications guide (PRODUCT, 7 and 8 December 2026): offered once
/// a first reminder is on, it says what holds the reminders back on this
/// phone, opens the phone's screen and sends a test notification a minute
/// later; once followed, its card never comes back.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pumpAndSettle();
    }
  }

  testWidgets('a first reminder offers the guide, which reads the phone', (
    tester,
  ) async {
    final db = KibuoDatabase(NativeDatabase.memory(), deviceId: 'guide');
    addTearDown(db.close);
    // Notifications allowed, the battery saver holding kibuo back.
    final notifier = FakeNotifier()
      ..allow = true
      ..free = false;
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: KibuoTheme.light(),
        locale: const Locale('fr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: appLanguages,
        home: RemindersScreen(
          store: ReminderStore(db),
          notifier: notifier,
          onChanged: () async {},
          hints: HintStore(db),
        ),
      ),
    );
    await settle(tester);
    const card =
        'Certains téléphones retardent les rappels pour économiser la '
        'batterie.';
    expect(find.text(card), findsNothing);

    // The first reminder turned on: the card, then the guide.
    await tester.tap(find.byType(Switch).first);
    await settle(tester);
    expect(find.text(card), findsOneWidget);
    await tester.tap(find.text('Voir comment régler ›'));
    await settle(tester);
    expect(find.text('Recevoir les rappels'), findsOneWidget);
    expect(find.text('Autorisées'), findsOneWidget);
    expect(find.text('Peut retenir kibuo'), findsOneWidget);

    await tester.tap(find.text('Ouvrir la batterie ›'));
    await settle(tester);
    expect(notifier.batteryOpened, 1);

    // At the foot of the guide, built once scrolled to.
    await tester.scrollUntilVisible(
      find.text('M’envoyer une notification d’essai'),
      300,
    );
    await tester.tap(find.text('M’envoyer une notification d’essai'));
    await settle(tester);
    final test = notifier.tested!;
    expect(test.id, testNoticeId);
    final wait = test.at.difference(DateTime.now()).inSeconds;
    expect(wait, inInclusiveRange(50, 60));

    // Back on Rappels et alertes: the card is gone for good.
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await settle(tester);
    expect(find.text(card), findsNothing);
    expect(await tester.runAsync(HintStore(db).notificationGuideShown), true);
    // The toast « Notification d'essai prévue » goes away on its own.
    await tester.pump(const Duration(seconds: 10));
  });
}
