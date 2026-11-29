import 'package:kibuo/data/account_repository.dart';
import 'package:kibuo/data/category_repository.dart';
import 'package:kibuo/data/currency_repository.dart';
import 'package:kibuo/data/database.dart';
import 'package:kibuo/data/transaction_repository.dart';
import 'package:kibuo/domain/export/csv_export.dart';
import 'package:kibuo/domain/money/currency.dart';
import 'package:kibuo/domain/money/exchange_rate.dart';

/// What a CSV export reads (PRODUCT: Export CSV, 29 November 2026).
class ExportBook {
  const ExportBook({
    required this.accounts,
    required this.operations,
    required this.main,
    required this.currencies,
    required this.rates,
    required this.categories,
  });

  /// Every account, the active ones first, each list in its own order.
  final List<ExportAccount> accounts;

  /// Every saved operation and draft, oldest first.
  final List<ExportOperation> operations;
  final CurrencyInfo main;

  /// The accounts' currencies, with or without their decimals as shown.
  final Map<String, CurrencyInfo> currencies;

  /// The latest rate of each to the main currency, as in the Aperçu.
  final Map<String, ExchangeRate> rates;

  /// The categories the operations use, and their parents.
  final Map<String, CategoryInfo> categories;

  CurrencyInfo currency(String code) => currencies[code] ?? currencyOf(code);
}

/// Reads an [ExportBook]: the operations as the balances count them
/// ([TransactionInfo.total], the rule of `AccountRepository.moves`), and
/// each account's start as its list shows it.
class ExportSource {
  ExportSource(this._db);

  final KibuoDatabase _db;

  Future<ExportBook> read() async {
    final accounts = AccountRepository(_db);
    final infos = [
      ...await accounts.accounts(),
      ...await accounts.accounts(archived: true),
    ];
    final currencyRepository = CurrencyRepository(_db);
    final code =
        await currencyRepository.primaryCurrency() ??
        (infos.isEmpty ? 'USD' : infos.first.currency);
    final main = await currencyRepository.currency(code);
    final currencies = {code: main};
    final rates = <String, ExchangeRate>{};
    for (final c in {for (final a in infos) a.currency}) {
      if (c == code) continue;
      currencies[c] = await currencyRepository.currency(c);
      final latest = await currencyRepository.latestRate(code, c);
      if (latest != null) rates[c] = latest.rate;
    }
    final currencyOfAccount = {for (final a in infos) a.id: a.currency};
    // Newest first from the repository: turned around.
    final all = (await TransactionRepository(_db).all(drafts: true)).reversed;
    final operations = [
      for (final t in all)
        if (t.counts || t.isDraft)
          ExportOperation(
            id: t.id,
            kind: t.kind,
            accountId: t.accountId,
            date: t.date.toLocal(),
            total: t.total,
            toAccountId: t.toAccountId,
            arrived: t.arrived,
            categoryId: t.categoryId,
            note: t.note,
            draft: t.isDraft,
            waitsForRate:
                t.isDraft &&
                t.kind != EntryKind.transfer &&
                t.rate == null &&
                t.paid.currency != currencyOfAccount[t.accountId],
          ),
    ];
    final categoryRepository = CategoryRepository(_db);
    final categories = <String, CategoryInfo>{};
    Future<void> add(String id) async {
      if (categories.containsKey(id)) return;
      final c = await categoryRepository.category(id);
      if (c == null) return;
      categories[id] = c;
      if (c.parentId case final parent?) await add(parent);
    }

    for (final id in {for (final o in operations) ?o.categoryId}) {
      await add(id);
    }
    return ExportBook(
      accounts: [
        for (final a in infos)
          ExportAccount(
            id: a.id,
            name: a.name,
            opening: a.opening,
            start: a.openingDate.toLocal(),
            archived: a.archived,
          ),
      ],
      operations: operations,
      main: main,
      currencies: currencies,
      rates: rates,
      categories: categories,
    );
  }
}
