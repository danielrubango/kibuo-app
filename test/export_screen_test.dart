import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kibuo/data/account_repository.dart';
import 'package:kibuo/data/currency_repository.dart';
import 'package:kibuo/data/database.dart';
import 'package:kibuo/data/export_source.dart';
import 'package:kibuo/data/transaction_repository.dart';
import 'package:kibuo/domain/money/money.dart';
import 'package:kibuo/l10n/app_localizations.dart';
import 'package:kibuo/ui/app_language.dart';
import 'package:kibuo/ui/backup/export_screen.dart';
import 'package:kibuo/ui/kit/buttons.dart';
import 'package:kibuo/ui/theme/kibuo_theme.dart';

/// The CSV export, one journey (PRODUCT: Export CSV, 29 November 2026): I
/// choose everything, the phone's share menu gets the file, and once an
/// app is chosen the screen closes.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late KibuoDatabase db;
  late String cca;
  final now = DateTime(2026, 11, 29, 19, 30);

  setUp(() async {
    db = KibuoDatabase(NativeDatabase.memory(), deviceId: 'p');
    await CurrencyRepository(db).setPrimaryCurrency('CDF');
    cca = await AccountRepository(db).create(
      name: 'CCa',
      type: AccountType.mobile,
      opening: const Money(5000000, 'CDF'),
      openingDate: DateTime(2026, 9, 1, 8),
    );
    final ops = TransactionRepository(db);
    Future<void> add(EntryKind kind, String category, int minor, DateTime at) =>
        ops.create(
          kind: kind,
          accountId: cca,
          categoryId: category,
          paid: Money(minor, 'CDF'),
          fees: 0,
          date: at,
        );
    await add(
      EntryKind.expense,
      'default-taxi',
      500000,
      DateTime(2026, 10, 10, 9),
    );
    await add(
      EntryKind.expense,
      'default-internet',
      1000000,
      DateTime(2026, 11, 18, 0, 33),
    );
    await add(
      EntryKind.income,
      'default-salary',
      15000000,
      DateTime(2026, 11, 25, 8),
    );
  });
  tearDown(() => db.close());

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pumpAndSettle();
    }
  }

  testWidgets('I export everything: the share menu gets the file, and the '
      'screen closes once an app is chosen', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.localesTestValue = const [Locale('fr')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    final shared = <(String, String)>[];
    var answer = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: KibuoTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: appLanguages,
        localeListResolutionCallback: (phone, _) => resolveAppLanguage(phone),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ExportScreen(
                      source: ExportSource(db),
                      now: () => now,
                      share: (name, text) async {
                        shared.add((name, text));
                        return answer;
                      },
                    ),
                  ),
                ),
                child: const Text('ouvrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('ouvrir'));
    await settle(tester);

    await tester.tap(find.text('Tout'));
    await settle(tester);
    // The menu closed without an app: the screen stays.
    await tester.tap(find.byType(KibuoButton));
    await settle(tester);
    expect(shared, hasLength(1));
    expect(find.byType(ExportScreen), findsOneWidget);

    answer = true;
    await tester.tap(find.byType(KibuoButton));
    await settle(tester);
    expect(find.byType(ExportScreen), findsNothing);

    final (name, text) = shared.last;
    expect(name, 'kibuo-2026-11-29-1930.csv');
    final rows = text.substring(1).split('\r\n')..removeLast();
    // The columns, CCa's start, then its three operations, oldest first.
    expect(rows, hasLength(5));
    expect(rows[1], startsWith('2026-09-01;08:00;'));
    expect(
      [for (final r in rows.skip(1)) r.split(';')[6]],
      ['50000', '-5000', '-10000', '150000'],
    );
    // Their sum is CCa's balance.
    final balance = (await AccountRepository(db).accounts()).single.balance;
    expect(balance, const Money(18500000, 'CDF'));
    await tester.pump(const Duration(seconds: 3));
  });
}
