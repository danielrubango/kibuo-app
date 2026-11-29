import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kibuo/data/account_repository.dart';
import 'package:kibuo/data/currency_repository.dart';
import 'package:kibuo/data/database.dart';
import 'package:kibuo/data/debt_repository.dart';
import 'package:kibuo/data/export_source.dart';
import 'package:kibuo/data/transaction_repository.dart';
import 'package:kibuo/domain/export/csv_export.dart';
import 'package:kibuo/domain/money/exchange_rate.dart';
import 'package:kibuo/domain/money/money.dart';

/// What the CSV export reads (PRODUCT: Export CSV, 29 November 2026): the
/// same moves as the balances, so the file adds up to them.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late KibuoDatabase db;
  late AccountRepository accounts;
  late TransactionRepository ops;
  final day = DateTime.utc(2026, 11, 15);
  final now = DateTime(2026, 12, 1, 9);

  setUp(() async {
    db = KibuoDatabase(NativeDatabase.memory(), deviceId: 'phone-1');
    accounts = AccountRepository(db);
    ops = TransactionRepository(db);
    final currencies = CurrencyRepository(db);
    await currencies.setPrimaryCurrency('CDF');
    await currencies.setRate('USD', 'CDF', RateValue.parse('2750'));
  });
  tearDown(() => db.close());

  test(
    "everything exported: each account's lines add up to its balance",
    () async {
      final bank = await accounts.create(
        name: 'Rawbank',
        type: AccountType.bank,
        opening: const Money(10000, 'USD'),
        openingDate: day,
      );
      final cca = await accounts.create(
        name: 'CCa',
        type: AccountType.mobile,
        opening: const Money(5000000, 'CDF'),
        openingDate: day,
      );
      final old = await accounts.create(
        name: 'Ancien',
        type: AccountType.cash,
        opening: const Money(300000, 'CDF'),
        openingDate: day,
      );
      Future<String> expense(
        String account,
        Money paid,
        DateTime date, {
        int fees = 0,
        ExchangeRate? rate,
        Occurrence? occurrence,
      }) => ops.create(
        kind: EntryKind.expense,
        accountId: account,
        categoryId: 'default-internet',
        paid: paid,
        fees: fees,
        date: date,
        rate: rate,
        occurrence: occurrence,
      );
      await ops.create(
        kind: EntryKind.income,
        accountId: bank,
        categoryId: 'default-salary',
        paid: const Money(120000, 'USD'),
        fees: 300,
        date: day.add(const Duration(days: 1)),
      );
      await expense(
        cca,
        const Money(1000000, 'CDF'),
        day.add(const Duration(days: 2)),
        fees: 5000,
      );
      // Paid in dollars from the franc account, at the changer's rate.
      await expense(
        cca,
        const Money(500, 'USD'),
        day.add(const Duration(days: 2, hours: 3)),
        rate: ExchangeRate(
          base: 'USD',
          quote: 'CDF',
          value: RateValue.parse('2800'),
        ),
      );
      await ops.createTransfer(
        fromId: bank,
        toId: cca,
        sent: const Money(2000, 'USD'),
        fees: 100,
        date: day.add(const Duration(days: 3)),
        rate: ExchangeRate(
          base: 'USD',
          quote: 'CDF',
          value: RateValue.parse('2750'),
        ),
      );
      // Before CCa's start: it counts, and the start moves back to it.
      await expense(
        cca,
        const Money(99900, 'CDF'),
        day.subtract(const Duration(hours: 1)),
      );
      // A debt and its repayment.
      final debts = DebtRepository(db);
      final debt = await debts.create(
        direction: DebtDirection.owe,
        person: 'Patrick',
        amount: const Money(10000, 'USD'),
        openedOn: day.add(const Duration(days: 4)),
        accountId: bank,
      );
      await debts.repay(
        debt,
        amount: const Money(3000, 'USD'),
        accountId: bank,
        date: day.add(const Duration(days: 5)),
      );
      await expense(
        old,
        const Money(100000, 'CDF'),
        day.add(const Duration(days: 1)),
      );
      await accounts.archive(old);
      // Set aside, deleted, or a draft: not in the balance, not in the file.
      await ops.ignore(
        await expense(
          cca,
          const Money(888, 'CDF'),
          day.add(const Duration(days: 6)),
        ),
      );
      await ops.delete(
        await expense(
          bank,
          const Money(777, 'USD'),
          day.add(const Duration(days: 6)),
        ),
      );
      const draft = Occurrence(ruleId: 'rule', day: 1, status: 'draft');
      await expense(
        cca,
        const Money(200000, 'CDF'),
        day.add(const Duration(days: 7)),
        occurrence: draft,
      );
      // A draft in euros, its rate still to come.
      await expense(
        cca,
        const Money(1500, 'EUR'),
        day.add(const Duration(days: 7, hours: 1)),
        occurrence: draft,
      );

      final book = await ExportSource(db).read();
      final everything = exportSpan(ExportPeriod.all, now: now, startDay: 1);
      final lines = exportLines(
        accounts: book.accounts,
        operations: book.operations,
        span: everything,
      );
      final balances = [
        ...await accounts.accounts(),
        ...await accounts.accounts(archived: true),
      ];
      expect(balances, hasLength(3));
      for (final a in balances) {
        final sum = lines
            .where((l) => l.account.id == a.id)
            .fold(0, (total, l) => total + l.amount!.minor);
        expect(sum, a.balance.minor, reason: a.name);
      }
      // Salary, two expenses and the early one, the transfer, the debt and
      // its repayment, Ancien's expense.
      expect(operationCount(lines), 8);
      // CCa's start moved back to the early expense, and opens its lines.
      final ccaLines = lines.where((l) => l.account.id == cca).toList();
      expect(ccaLines.first.kind, ExportLineKind.opening);
      expect(
        ccaLines.first.at,
        day.subtract(const Duration(hours: 1)).toLocal(),
      );
      expect(ccaLines[1].at, ccaLines.first.at);

      final withDrafts = exportLines(
        accounts: book.accounts,
        operations: book.operations,
        span: everything,
        drafts: true,
      );
      expect(operationCount(withDrafts), 10);
      final drafts = withDrafts.where((l) => l.draft).toList();
      expect(
        [for (final d in drafts) d.amount],
        [const Money(-200000, 'CDF'), null],
      );
    },
  );
}
