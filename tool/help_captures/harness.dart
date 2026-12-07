// The help's images (PRODUCT: Aide et support, 7 December 2026): real
// screens of kibuo with example data, in French or English
// (KIBUO_LANGUE=en) and light or « Nuit » (KIBUO_NUIT=1), at 390 × 844.
// Each scene of this folder snaps its screens under a name of its own and
// notes where the finger goes on them; tool/help_images.sh runs them all,
// in both languages and both palettes, and makes the app's images.
//
//   KIBUO_LANGUE=en flutter test --update-goldens tool/help_captures/
//
// Images land in tool/screens_out/help/<fr|en>-<clair|nuit>/, the fingers
// in tool/screens_out/help/fingers/ (both ignored by git).
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kibuo/data/account_repository.dart';
import 'package:kibuo/data/attachment_repository.dart';
import 'package:kibuo/data/category_repository.dart';
import 'package:kibuo/data/currency_repository.dart';
import 'package:kibuo/data/database.dart';
import 'package:kibuo/data/debt_repository.dart';
import 'package:kibuo/data/project_repository.dart';
import 'package:kibuo/data/transaction_repository.dart';
import 'package:kibuo/domain/money/money.dart';
import 'package:kibuo/l10n/app_localizations.dart';
import 'package:kibuo/ui/app_language.dart';
import 'package:kibuo/ui/theme/kibuo_colors.dart';
import 'package:kibuo/ui/theme/kibuo_theme.dart';
import 'package:kibuo/ui/transactions/entry_screen.dart';

/// « fr » or « en ».
final helpLanguage = Platform.environment['KIBUO_LANGUE'] == 'en' ? 'en' : 'fr';

/// The screens in « Nuit » rather than in the light palette.
final helpNight = Platform.environment['KIBUO_NUIT'] == '1';

/// The app's texts in the capture's language: find widgets by them, never
/// by French words, so a scene runs in both languages.
final AppLocalizations l = lookupAppLocalizations(Locale(helpLanguage));

/// A name in the capture's language: `say('Voyage', 'Trip')`.
String say(String fr, String en) => helpLanguage == 'en' ? en : fr;

/// Sets up a file of scenes: the fonts once, and its fingers written when
/// all its scenes have run, under [scene].
void setUpHelp(String scene) {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  setUpAll(_loadFonts);
  tearDownAll(() {
    final file = File(
      'tool/screens_out/help/fingers/$helpLanguage-$scene.json',
    );
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert(_fingers),
    );
  });
}

Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(
        File(f).readAsBytes().then((b) => ByteData.view(b.buffer)),
      );
    }
    await loader.load();
  }

  await load('Inter', ['assets/fonts/Inter.ttf']);
  await load('PlusJakartaSans', ['assets/fonts/PlusJakartaSans.ttf']);
  await load('SpaceGrotesk', ['assets/fonts/SpaceGrotesk.ttf']);
  await load('PhosphorRegular', ['assets/icons/Phosphor.ttf']);
  await load('PhosphorBold', ['assets/icons/Phosphor-Bold.ttf']);
  await load('PhosphorFill', ['assets/icons/Phosphor-Fill.ttf']);
  final sdk = File(Platform.resolvedExecutable).parent.parent.parent.parent;
  await load('MaterialIcons', [
    '${sdk.path}/artifacts/material_fonts/MaterialIcons-Regular.otf',
  ]);
}

/// The phone's plugins that kibuo's screens call, answered with nothing,
/// and the phone's country, the United States, as in the other captures.
void quietPlugins(WidgetTester tester) {
  for (final name in [
    'plugins.it_nomads.com/flutter_secure_storage',
    'kibuo/privacy',
    'kibuo/folder',
    'kibuo/backup-file',
    'kibuo/auto-backup',
    'dexterous.com/flutter/local_notifications',
  ]) {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      MethodChannel(name),
      (call) async => call.method == 'readAll' ? <String, String>{} : null,
    );
  }
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('kibuo/device'),
    (call) async => 'US',
  );
}

/// Shows [home] on a phone of 390 × 844, its status and gesture bars
/// included, in the capture's language and palette.
Future<void> showScreen(WidgetTester tester, Widget home) async {
  KibuoColors.current = helpNight ? KibuoPalette.night : KibuoPalette.day;
  tester.view.physicalSize = const Size(780, 1688);
  tester.view.devicePixelRatio = 2;
  tester.view.padding = const FakeViewPadding(top: 48, bottom: 48);
  tester.view.viewPadding = const FakeViewPadding(top: 48, bottom: 48);
  addTearDown(tester.view.reset);
  final locale = helpLanguage == 'en'
      ? const Locale('en', 'US')
      : const Locale('fr', 'US');
  tester.platformDispatcher.localesTestValue = [locale];
  tester.platformDispatcher.localeTestValue = locale;
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  addTearDown(tester.platformDispatcher.clearLocaleTestValue);
  await tester.pumpWidget(
    MaterialApp(
      key: UniqueKey(),
      debugShowCheckedModeBanner: false,
      theme: KibuoTheme.light(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: appLanguages,
      localeListResolutionCallback: (phone, _) => resolveAppLanguage(phone),
      home: home,
      // The phone's gesture bar, as on the device.
      builder: (context, child) => Stack(
        children: [
          child!,
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 24,
            child: IgnorePointer(
              child: Center(
                child: SizedBox(
                  width: 108,
                  height: 4,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: helpNight
                          ? const Color(0x66FFFFFF)
                          : const Color(0x660E1320),
                      borderRadius: const BorderRadius.all(Radius.circular(2)),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
  await wait(tester, 20);
}

/// Lets the screen run a moment: a looping tip or a blinking caret never
/// settles, and the database answers outside the test's clock.
Future<void> wait(WidgetTester tester, [int times = 10]) async {
  for (var i = 0; i < times; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pump(const Duration(milliseconds: 200));
  }
}

/// Snaps the screen as the help's image [name] (« plus », « projects »):
/// one name per screen and state, shared by every answer that shows it.
Future<void> snap(WidgetTester tester, String name) async {
  await tester.pump(const Duration(milliseconds: 400));
  final palette = helpNight ? 'nuit' : 'clair';
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('../screens_out/help/$helpLanguage-$palette/$name.png'),
  );
}

final _fingers = <String, List<int>>{};

/// Notes, under [key] (« plus.projects »), where the finger goes on the
/// screen shown: the centre of [target], or at [x] across, beside a label
/// whose row leaves room, so the label stays readable.
void finger(WidgetTester tester, String key, Finder target, {double? x}) {
  final centre = tester.getCenter(target.first);
  _fingers[key] = [(x ?? centre.dx).round(), centre.dy.round()];
}

/// The example data every scene starts from, so a screen looks the same in
/// every answer: M-Pesa and cash, a few operations this month, a project
/// with money put aside, and a debt.
class HelpWorld {
  HelpWorld._(this.db, this.data, this.mpesa, this.cash);

  final KibuoDatabase db;
  final EntryData data;

  /// The two accounts' ids.
  final String mpesa;
  final String cash;
}

/// [days] ago this month, the 1st at the earliest, at a time of day an
/// operation is noted (« 00:00 » looks made up); today, never later than
/// now, which would make it an operation to come.
DateTime daysAgo(int days, {int hour = 9, int minute = 30}) {
  final now = DateTime.now();
  final day = math.max(1, now.day - days);
  final at = DateTime(now.year, now.month, day, hour, minute);
  if (!at.isAfter(now)) return at;
  final earlier = now.subtract(const Duration(minutes: 20));
  return earlier.day == now.day ? earlier : DateTime(now.year, now.month, day);
}

Future<HelpWorld> exampleWorld(WidgetTester tester) async {
  final db = KibuoDatabase(NativeDatabase.memory(), deviceId: 'aide');
  addTearDown(db.close);
  final data = EntryData(
    accounts: AccountRepository(db),
    categories: CategoryRepository(db),
    currencies: CurrencyRepository(db),
    transactions: TransactionRepository(db),
    attachments: AttachmentRepository.withFiles(db, MemoryFiles()),
    debts: DebtRepository(db),
    projects: ProjectRepository(db),
  );
  final now = DateTime.now();
  late String mpesa;
  late String cash;
  await tester.runAsync(() async {
    await data.currencies.ensurePrimaryCurrency('CD');
    final start = DateTime.utc(now.year, now.month);
    mpesa = await data.accounts.create(
      name: 'M-Pesa',
      type: AccountType.mobile,
      opening: const Money(48000000, 'CDF'),
      openingDate: start,
    );
    cash = await data.accounts.create(
      name: say('Espèces', 'Cash'),
      type: AccountType.cash,
      opening: const Money(6500000, 'CDF'),
      openingDate: start,
    );
    for (final (kind, account, category, minor, ago, hour, minute) in [
      (EntryKind.income, mpesa, 'default-salary', 60000000, 6, 8, 40),
      (EntryKind.expense, mpesa, 'default-rent', 15000000, 5, 10, 15),
      (EntryKind.expense, cash, 'default-groceries', 4500000, 2, 17, 50),
      (EntryKind.expense, cash, 'default-taxi', 700000, 0, 7, 55),
    ]) {
      await data.transactions.create(
        kind: kind,
        accountId: account,
        categoryId: category,
        paid: Money(minor, 'CDF'),
        fees: 0,
        date: daysAgo(ago, hour: hour, minute: minute),
      );
    }
    final trip = await data.projects!.create(
      name: say('Voyage', 'Trip'),
      icon: 'airplane',
      accountId: mpesa,
      goal: 50000000,
      startedOn: DateTime(now.year, now.month),
    );
    await data.projects!.putAside(trip, amount: 15000000, date: daysAgo(1));
    await data.debts!.create(
      direction: DebtDirection.owe,
      person: 'Patrick',
      amount: const Money(4000000, 'CDF'),
      openedOn: daysAgo(3),
      due: DateTime(now.year, now.month, now.day).add(const Duration(days: 20)),
    );
  });
  return HelpWorld._(db, data, mpesa, cash);
}

/// Types [digits] on kibuo's own keypad.
Future<void> typeDigits(WidgetTester tester, String digits) async {
  for (final d in digits.split('')) {
    await tester.tap(find.text(d).last);
    await tester.pump();
  }
}
