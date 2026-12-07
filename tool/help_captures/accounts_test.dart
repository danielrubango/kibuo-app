// The help's images of a balance corrected (Plus › Comptes, then the
// account's form and « Corriger le solde »), of a draft in Opérations and of
// the Budgets page. See harness.dart.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kibuo/data/budget_repository.dart';
import 'package:kibuo/data/hint_store.dart';
import 'package:kibuo/data/recurring_repository.dart';
import 'package:kibuo/domain/money/money.dart';
import 'package:kibuo/domain/recurrences/schedule.dart';
import 'package:kibuo/domain/transactions/entry_total.dart';
import 'package:kibuo/ui/shell/app_shell.dart';
import 'package:kibuo/ui/start/data_gate.dart';

import 'harness.dart';

void main() {
  setUpHelp('accounts');

  testWidgets('A balance corrected from Plus › Comptes', (tester) async {
    quietPlugins(tester);
    final world = await exampleWorld(tester);
    await showScreen(
      tester,
      KibuoData(database: world.db, child: const AppShell()),
    );
    await tester.tap(find.text(l.tabMore).last);
    await wait(tester);
    await tester.tap(find.text(l.accountsTitle).last);
    await wait(tester);
    await snap(tester, 'accounts');
    // Between « CDF · 780 000 FC libres » and the balance, in both
    // languages.
    finger(tester, 'accounts.mpesa', find.text('M-Pesa'), x: 220);

    // The account's form, « Solde actuel » typed again.
    await tester.tap(find.text('M-Pesa').first);
    await wait(tester);
    await tester.tap(find.text(l.accountCurrentBalance));
    await wait(tester, 4);
    await typeDigits(tester, '912500');
    await tester.tap(find.text(l.keypadDone));
    await wait(tester);
    // The keypad had pushed the form up: back to its top, « Type de
    // compte » whole.
    await tester.drag(
      find
          .ancestor(
            of: find.text(l.accountCurrentBalance),
            matching: find.byType(Scrollable),
          )
          .first,
      const Offset(0, 300),
    );
    await wait(tester);
    await snap(tester, 'account-edit');
    finger(tester, 'accountEdit.save', find.text(l.accountSave), x: 290);

    await tester.tap(find.text(l.accountSave));
    await wait(tester);
    await snap(tester, 'account-adjust');
    // Past « Ajouter la régularisation », which ends at 290.
    finger(tester, 'accountAdjust.add', find.text(l.adjustAdd), x: 330);
  });

  testWidgets('A draft of today in Opérations', (tester) async {
    quietPlugins(tester);
    final world = await exampleWorld(tester);
    await tester.runAsync(() async {
      // Internet, each month from today, waiting for a yes: kibuo makes
      // today's draft when it opens.
      final now = DateTime.now();
      await RecurringRepository(world.db).create(
        kind: EntryKind.expense,
        accountId: world.mpesa,
        categoryId: 'default-internet',
        amount: const Money(3500000, 'CDF'),
        unit: RepeatUnit.month,
        start: DateTime(now.year, now.month, now.day),
        asDraft: true,
      );
      // The month swipe was shown already.
      await HintStore(world.db).swipeDone();
    });
    await showScreen(
      tester,
      KibuoData(database: world.db, child: const AppShell()),
    );
    await tester.tap(find.text(l.tabOperations).last);
    await wait(tester);
    await snap(tester, 'operations-draft');
  });

  testWidgets('The Budgets page', (tester) async {
    quietPlugins(tester);
    final world = await exampleWorld(tester);
    await tester.runAsync(() async {
      final now = DateTime.now();
      final month = now.year * 100 + now.month;
      // Electricity on top of the rent: Logement goes past its budget.
      await world.data.transactions.create(
        kind: EntryKind.expense,
        accountId: world.mpesa,
        categoryId: 'default-electricity',
        paid: const Money(1800000, 'CDF'),
        fees: 0,
        date: daysAgo(3),
      );
      final budgets = BudgetRepository(world.db);
      // Over (105 %), almost reached (90 %), calm (23 %).
      for (final (category, minor) in [
        ('default-housing', 16000000),
        ('default-groceries', 5000000),
        ('default-transport', 3000000),
      ]) {
        await budgets.create(
          categoryId: category,
          amount: Money(minor, 'CDF'),
          fromMonth: month,
        );
      }
    });
    await showScreen(
      tester,
      KibuoData(database: world.db, child: const AppShell()),
    );
    await tester.tap(find.text(l.tabMore).last);
    await wait(tester);
    await tester.tap(find.text(l.budgetsTitle).last);
    await wait(tester);
    await snap(tester, 'budgets');
  });
}
