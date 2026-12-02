import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kibuo/data/account_repository.dart';
import 'package:kibuo/data/attachment_repository.dart';
import 'package:kibuo/data/backup_service.dart';
import 'package:kibuo/data/budget_repository.dart';
import 'package:kibuo/data/category_repository.dart';
import 'package:kibuo/data/currency_repository.dart';
import 'package:kibuo/data/database.dart';
import 'package:kibuo/data/debt_repository.dart';
import 'package:kibuo/data/first_steps_store.dart';
import 'package:kibuo/data/month_start_store.dart';
import 'package:kibuo/data/transaction_repository.dart';
import 'package:kibuo/domain/budgets/budget_status.dart';
import 'package:kibuo/domain/money/money.dart';
import 'package:kibuo/domain/start/first_steps.dart';
import 'package:kibuo/l10n/app_localizations.dart';
import 'package:kibuo/ui/app_language.dart';
import 'package:kibuo/ui/home/first_steps_card.dart';
import 'package:kibuo/ui/home/home_screen.dart';
import 'package:kibuo/ui/kit/buttons.dart';
import 'package:kibuo/ui/kit/toast.dart';
import 'package:kibuo/ui/month_start.dart';
import 'package:kibuo/ui/settings/month_start_sheet.dart';
import 'package:kibuo/ui/theme/kibuo_theme.dart';
import 'package:kibuo/ui/transactions/entry_screen.dart';

import 'support/memory_vault.dart';

/// « Pour bien démarrer » on a new app's Accueil (PRODUCT, 2 December
/// 2026): each step ticks itself once done and stays so; « Masquer » takes
/// the card away; fully ticked, it leaves once kibuo is opened again.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late KibuoDatabase db;
  late EntryData data;
  late BackupService backups;
  late String mpesa;
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day, 9);

  setUp(() async {
    db = KibuoDatabase(NativeDatabase.memory(), deviceId: 'p');
    backups = BackupService(
      db: db,
      appFolder: () async => Directory.systemTemp,
      vault: MemoryVault(),
    );
    data = EntryData(
      accounts: AccountRepository(db),
      categories: CategoryRepository(db),
      currencies: CurrencyRepository(db),
      transactions: TransactionRepository(db),
      attachments: AttachmentRepository.withFiles(db, MemoryFiles()),
      debts: DebtRepository(db),
      backups: backups,
    );
    await data.currencies.ensurePrimaryCurrency('US');
    mpesa = await data.accounts.create(
      name: 'M-Pesa',
      type: AccountType.mobile,
      opening: const Money(100000, 'USD'),
      openingDate: today,
    );
  });
  tearDown(() async {
    monthStartChoice.value = 1;
    await db.close();
  });

  Future<String> expense(String categoryId) => data.transactions.create(
    kind: EntryKind.expense,
    accountId: mpesa,
    categoryId: categoryId,
    paid: const Money(500, 'USD'),
    fees: 0,
    date: today,
  );

  // Money lent from M-Pesa: it leaves the account.
  Future<void> receivable() => DebtRepository(db).create(
    direction: DebtDirection.owed,
    person: 'Papy',
    amount: const Money(2000, 'USD'),
    openedOn: today,
    accountId: mpesa,
  );

  Future<void> budget() => BudgetRepository(db).create(
    categoryId: 'default-taxi',
    amount: const Money(5000, 'USD'),
    fromMonth: monthKey(periodOf(now).month),
  );

  test('each step ticks itself once done, and stays ticked', () async {
    final loader = FirstStepsLoader(db: db, data: data);
    await FirstStepsStore(db).start(backupOn: false);
    expect((await loader.load())!.steps, FirstStep.values);

    // A balance corrected, money lent: no first expense yet.
    await data.categories.categories(CategoryKind.out);
    await expense(adjustmentCategoryId(CategoryKind.out));
    await receivable();
    expect((await loader.load())!.ticked, {FirstStep.debt});

    final taxi = await expense('default-taxi');
    await MonthStartStore(db).write(25);
    await budget();
    await backups.setAuto(on: true);
    expect((await loader.load())!.complete, isTrue);

    // Undone since: still ticked.
    await data.transactions.delete(taxi);
    await backups.setAuto(on: false);
    expect((await loader.load())!.complete, isTrue);
  });

  test('back from Android\'s folder picker with the last step done: the '
      'card is seen fully ticked before it leaves', () {
    final end = FirstStepsEnd();
    expect(end.leaves(complete: false), isFalse, reason: '4 of 5');
    // The folder chosen in Sauvegarde: kibuo is back, the backup now on.
    end.opened();
    expect(end.leaves(complete: true), isFalse, reason: 'shown, 5 of 5');
    expect(end.leaves(complete: true), isFalse, reason: 'kibuo still open');
    end.opened();
    expect(end.leaves(complete: true), isTrue);
  });

  group('on Accueil', () {
    final refresh = ValueNotifier<int>(0);
    final opened = <FirstStep>[];

    Future<void> settle(WidgetTester tester) async {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pumpAndSettle();
    }

    Future<void> start(WidgetTester tester) async {
      opened.clear();
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.localesTestValue = const [Locale('fr')];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      await tester.pumpWidget(
        MaterialApp(
          theme: KibuoTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: appLanguages,
          localeListResolutionCallback: (phone, _) => resolveAppLanguage(phone),
          home: Scaffold(
            body: Builder(
              builder: (context) => HomeScreen(
                data: data,
                refresh: refresh,
                firstSteps: FirstStepsLoader(db: db, data: data),
                // As the app does for the month; the others open screens.
                onFirstStep: (step) async {
                  opened.add(step);
                  if (step == FirstStep.monthStart) {
                    await showMonthStartSheet(context, MonthStartStore(db));
                  }
                },
              ),
            ),
          ),
        ),
      );
      await settle(tester);
    }

    FirstStepsProgress? card(WidgetTester tester) {
      final found = find.byType(FirstStepsCard);
      if (found.evaluate().isEmpty) return null;
      return tester.widget<FirstStepsCard>(found).progress;
    }

    testWidgets('a step touched leads to its place; the month\'s day saved, '
        'even the 1st as it was, ticks its step', (tester) async {
      await FirstStepsStore(db).start(backupOn: false);
      await start(tester);
      expect(card(tester)!.done, 0);

      await tester.tap(find.text('Noter une première dépense'));
      await settle(tester);
      expect(opened, [FirstStep.expense]);

      await tester.tap(find.text('Régler le début du mois'));
      await settle(tester);
      await tester.tap(find.widgetWithText(KibuoButton, 'Enregistrer'));
      await settle(tester);
      expect(card(tester)!.ticked, {FirstStep.monthStart});

      // Ticked, it leads nowhere any more.
      await tester.tap(find.text('Régler le début du mois'));
      await settle(tester);
      expect(opened, [FirstStep.expense, FirstStep.monthStart]);
    });

    testWidgets('« Masquer »: away at once, « Annuler » a moment brings it '
        'back; then away for good', (tester) async {
      await FirstStepsStore(db).start(backupOn: false);
      await start(tester);
      await tester.ensureVisible(find.text('Masquer'));
      await tester.tap(find.text('Masquer'));
      await settle(tester);
      expect(card(tester), isNull);
      await tester.tap(find.text('Annuler'));
      await settle(tester);
      expect(card(tester), isNotNull);

      await tester.ensureVisible(find.text('Masquer'));
      await tester.tap(find.text('Masquer'));
      await settle(tester);
      await tester.pump(toastWithActionFor);
      refresh.value++;
      await settle(tester);
      expect(card(tester), isNull);
      expect(await FirstStepsStore(db).steps(), isEmpty);
    });

    testWidgets('every step ticked: the card stays, fully ticked, until '
        'kibuo is opened again, then leaves for good', (tester) async {
      await FirstStepsStore(db).start(backupOn: true);
      await expense('default-taxi');
      await MonthStartStore(db).write(25);
      await receivable();
      await start(tester);
      expect(card(tester)!.done, 3);

      await budget();
      refresh.value++;
      await settle(tester);
      expect(card(tester)!.complete, isTrue);
      refresh.value++;
      await settle(tester);
      expect(card(tester)!.complete, isTrue, reason: 'kibuo still open');

      // kibuo left for another app, then opened again.
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await settle(tester);
      expect(card(tester), isNull);
      expect(await FirstStepsStore(db).steps(), isEmpty);
    });

    testWidgets('found fully ticked as kibuo starts: it leaves at once', (
      tester,
    ) async {
      await FirstStepsStore(db).start(backupOn: true);
      await expense('default-taxi');
      await MonthStartStore(db).write(25);
      await receivable();
      await budget();
      await start(tester);
      expect(card(tester), isNull);
      expect(await FirstStepsStore(db).steps(), isEmpty);
    });
  });
}
