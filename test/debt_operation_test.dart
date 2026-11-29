import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kibuo/data/account_repository.dart';
import 'package:kibuo/data/attachment_repository.dart';
import 'package:kibuo/data/category_repository.dart';
import 'package:kibuo/data/currency_repository.dart';
import 'package:kibuo/data/database.dart';
import 'package:kibuo/data/debt_repository.dart';
import 'package:kibuo/data/transaction_repository.dart';
import 'package:kibuo/domain/money/money.dart';
import 'package:kibuo/l10n/app_localizations.dart';
import 'package:kibuo/ui/app_language.dart';
import 'package:kibuo/ui/obligations/debt_screen.dart';
import 'package:kibuo/ui/theme/kibuo_theme.dart';
import 'package:kibuo/ui/transactions/entry_screen.dart';
import 'package:kibuo/ui/transactions/operation_screens.dart';

String plain(String s) => s.replaceAll(RegExp('[  ]'), ' ');

/// A debt's operations: their time, and the floor when their account
/// changes (PRODUCT, 29 November 2026).
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late KibuoDatabase db;
  late EntryData data;
  late DebtRepository debts;
  late String mpesa;
  late String debt;
  final now = DateTime(2026, 11, 23, 15);

  setUp(() async {
    db = KibuoDatabase(NativeDatabase.memory(), deviceId: 'p');
    debts = DebtRepository(db);
    data = EntryData(
      accounts: AccountRepository(db),
      categories: CategoryRepository(db),
      currencies: CurrencyRepository(db),
      transactions: TransactionRepository(db),
      attachments: AttachmentRepository.withFiles(db, MemoryFiles()),
      debts: debts,
    );
    await data.currencies.ensurePrimaryCurrency('US');
    mpesa = await data.accounts.create(
      name: 'M-Pesa',
      type: AccountType.mobile,
      opening: const Money(10000, 'USD'),
      openingDate: DateTime.utc(2026),
    );
    // 200 $ borrowed from Patrick on M-Pesa, the 1st at 10:00.
    debt = await debts.create(
      direction: DebtDirection.owe,
      person: 'Patrick',
      amount: const Money(20000, 'USD'),
      openedOn: DateTime(2026, 11, 1, 10),
      accountId: mpesa,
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

  Future<void> show(WidgetTester tester, Widget screen) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.localesTestValue = const [Locale('fr')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(
      MaterialApp(
        theme: KibuoTheme.light(),
        // A phone set to 12 hours: the French clock is a 24-hour one, and
        // « 8 » typed after noon is 08 all the same (CAS-PARTICULIERS).
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
          child: child!,
        ),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: appLanguages,
        localeListResolutionCallback: (phone, _) => resolveAppLanguage(phone),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () =>
                    Navigator.of(context)
                        .push(MaterialPageRoute<void>(builder: (_) => screen)),
                child: const Text('ouvrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('ouvrir'));
    await settle(tester);
  }

  /// The clock, typed in: [hour] and [minute].
  Future<void> typeTime(WidgetTester tester, String hour, String minute) async {
    expect(find.byType(DatePickerDialog), findsNothing);
    expect(find.byType(TimePickerDialog), findsOneWidget);
    await tester.tap(find.byIcon(Icons.keyboard_outlined));
    await tester.pumpAndSettle();
    final fields = find.descendant(
      of: find.byType(TimePickerDialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(fields.first, hour);
    await tester.enterText(fields.last, minute);
    await tester.tap(find.text('OK'));
    await settle(tester);
  }

  testWidgets('a debt’s operation: its time changes on its own', (
    tester,
  ) async {
    final borrowed = (await data.transactions.all()).single;
    await show(tester, OperationDetailScreen(data: data, id: borrowed.id));
    await tester.tap(find.text('Modifier'));
    await settle(tester);

    await tester.tap(find.text('Heure'));
    await settle(tester);
    await typeTime(tester, '8', '15');
    await tester.tap(find.text('Enregistrer'));
    await settle(tester);

    final t = (await data.transactions.all()).single;
    expect(t.date.toLocal(), DateTime(2026, 11, 1, 8, 15));
  });

  testWidgets('a repayment moved to an account that cannot pay: refused', (
    tester,
  ) async {
    await data.accounts.create(
      name: 'Poche',
      type: AccountType.cash,
      opening: const Money(0, 'USD'),
      openingDate: DateTime.utc(2026),
    );
    final id = await debts.repay(
      debt,
      amount: const Money(15000, 'USD'),
      accountId: mpesa,
      date: DateTime(2026, 11, 20, 9),
    );
    await show(tester, OperationDetailScreen(data: data, id: id));
    await tester.tap(find.text('Modifier'));
    await settle(tester);
    // The sheet's line, above the detail's.
    await tester.tap(find.text('Compte').last);
    await settle(tester);
    await tester.tap(find.text('Poche'));
    await settle(tester);
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Text && plain(w.data ?? '') == '0,00 \$ disponibles sur Poche',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Enregistrer'));
    await settle(tester);
    final t = (await data.transactions.all()).firstWhere((t) => t.id == id);
    expect(t.accountId, mpesa, reason: 'nothing saved');
  });

  testWidgets('a repayment on another day starts at noon; its time alone', (
    tester,
  ) async {
    await show(
      tester,
      DebtScreen(data: data, debts: debts, id: debt, now: () => now),
    );
    await tester.tap(find.text('Rembourser'));
    await settle(tester);
    await tester.tap(find.text('Date'));
    await settle(tester);
    await tester.tap(find.text('20'));
    await tester.tap(find.text('OK'));
    await settle(tester);
    // « 12:00 › »: the line's value, with its arrow.
    expect(find.textContaining('12:00'), findsOneWidget);

    await tester.tap(find.text('Heure'));
    await settle(tester);
    await typeTime(tester, '8', '15');
    await tester.tap(find.text('Rembourser').last);
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 200));
    }
    final repaid = (await data.transactions.all()).firstWhere(
      (t) => t.kind == EntryKind.expense,
    );
    expect(repaid.date.toLocal(), DateTime(2026, 11, 20, 8, 15));
    await tester.pump(const Duration(seconds: 7));
    await settle(tester);
    await tester.pump(const Duration(seconds: 3));
  });
}
