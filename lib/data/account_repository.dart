import 'package:drift/drift.dart';
import 'package:kibuo/data/currency_repository.dart';
import 'package:kibuo/data/database.dart';
import 'package:kibuo/domain/accounts/account_type.dart';
import 'package:kibuo/domain/accounts/overdraft.dart';
import 'package:kibuo/domain/money/money.dart';
import 'package:kibuo/domain/sync/hybrid_clock.dart';
import 'package:uuid/uuid.dart';

export 'package:kibuo/domain/accounts/account_type.dart';
export 'package:kibuo/domain/accounts/overdraft.dart';

/// What an operation changed in an account's balance, in the account's
/// currency; [debt] when it lent, borrowed or paid back.
typedef AccountMove = ({
  String transaction,
  String account,
  DateTime at,
  int change,
  bool debt,
});

/// An account as the screens show it.
class AccountInfo {
  const AccountInfo({
    required this.id,
    required this.name,
    required this.type,
    required this.opening,
    required this.openingDate,
    required this.balance,
    required this.archived,
    this.overdraft = Overdraft.none,
  });

  final String id;
  final String name;
  final AccountType type;

  /// The starting balance, on [openingDate]: the day chosen, or the first
  /// operation dated before it (PRODUCT, 29 November 2026).
  final Money opening;
  final DateTime openingDate;

  /// Today's balance: the starting balance, then its transactions.
  final Money balance;
  final bool archived;

  /// How far below zero the balance may go (PRODUCT).
  final Overdraft overdraft;

  String get currency => opening.currency;
}

/// A type the user created, with its icon.
class CustomAccountType {
  const CustomAccountType({
    required this.id,
    required this.name,
    required this.icon,
  });

  final String id;
  final String name;

  /// The Phosphor icon's name.
  final String icon;

  AccountType get type => AccountType.custom(id);
}

/// The user's accounts and account types. Every write carries the sync
/// metadata of ADR 0003.
class AccountRepository {
  AccountRepository(this._db);

  final KibuoDatabase _db;
  HybridClock? _clock;

  Future<int> _nextVersion() async {
    _clock ??= HybridClock(last: await _db.lastVersion());
    return _clock!.next();
  }

  static String _cleanName(String name) {
    final clean = name.trim();
    if (clean.isEmpty) throw ArgumentError.value(name, 'name', 'is empty');
    return clean;
  }

  /// Adds an account holding [opening] on [openingDate]; returns its id.
  Future<String> create({
    required String name,
    required AccountType type,
    required Money opening,
    required DateTime openingDate,
    Overdraft overdraft = Overdraft.none,
  }) async {
    final clean = _cleanName(name);
    await CurrencyRepository(_db).addCurrency(opening.currency);
    final id = const Uuid().v7();
    final last = _db.accounts.position.max();
    final position =
        await (_db.selectOnly(
          _db.accounts,
        )..addColumns([last])).map((r) => r.read(last)).getSingle() ??
        0;
    await _db
        .into(_db.accounts)
        .insert(
          AccountsCompanion.insert(
            id: id,
            version: await _nextVersion(),
            deviceId: _db.deviceId,
            name: clean,
            type: type.key,
            currency: opening.currency,
            openingBalance: opening.minor,
            openingDate: openingDate.toUtc(),
            overdraftAllowed: Value(overdraft.allowed),
            overdraftLimit: Value(overdraft.limit),
            position: position + 1,
          ),
        );
    return id;
  }

  /// Renames [id], changes its type or its overdraft. Its currency and
  /// starting balance are set once, at creation.
  Future<void> update(
    String id, {
    required String name,
    required AccountType type,
    Overdraft? overdraft,
  }) => _write(
    id,
    AccountsCompanion(
      name: Value(_cleanName(name)),
      type: Value(type.key),
      overdraftAllowed: overdraft == null
          ? const Value.absent()
          : Value(overdraft.allowed),
      overdraftLimit: overdraft == null
          ? const Value.absent()
          : Value(overdraft.limit),
    ),
  );

  /// Takes the account out of lists and totals, or back with [archived]
  /// false. Its transactions stay.
  Future<void> archive(String id, {bool archived = true}) =>
      _write(id, AccountsCompanion(archived: Value(archived)));

  /// The active accounts, or the archived ones, in the order they were
  /// created.
  Future<List<AccountInfo>> accounts({bool archived = false}) async {
    final rows =
        await (_db.select(_db.accounts)
              ..where((a) => a.deleted.not() & a.archived.equals(archived))
              ..orderBy([(a) => OrderingTerm.asc(a.position)]))
            .get();
    final changes = await _balanceChanges();
    // The start moves back to the first operation dated before it.
    DateTime startOf(AccountRow r) {
      final first = changes[r.id]?.first.toUtc();
      final start = r.openingDate.toUtc();
      return first != null && first.isBefore(start) ? first : start;
    }

    return [
      for (final r in rows)
        AccountInfo(
          id: r.id,
          name: r.name,
          type: AccountType.fromKey(r.type),
          opening: Money(r.openingBalance, r.currency),
          openingDate: startOf(r),
          balance: Money(
            r.openingBalance + (changes[r.id]?.change ?? 0),
            r.currency,
          ),
          archived: r.archived,
          overdraft: Overdraft(
            allowed: r.overdraftAllowed,
            limit: r.overdraftLimit,
          ),
        ),
    ];
  }

  /// What each saved operation changed in each account, whatever its date
  /// (drafts, ignored and deleted ones aside): income less fees, expenses
  /// plus fees, a transfer's amount plus fees from the sending account and
  /// what arrived to the other. The one rule of what counts in an account:
  /// its balance is the sum of these, and the Aperçu reads them. An
  /// operation dated before the account's start counts too, and moves the
  /// start back to it (PRODUCT, 29 November 2026).
  static const _movesSql =
      'SELECT t.id AS tx, t.account_id AS account, t.date AS date, '
      't.debt_id IS NOT NULL AS debt, CASE '
      'WHEN t.kind = \'in\' THEN t.converted - t.fees '
      'WHEN t.kind = \'move\' THEN -(t.amount + t.fees) '
      'ELSE -(t.converted + t.fees) END AS change '
      'FROM transactions t '
      'WHERE t.deleted = 0 AND t.status = \'done\' '
      'UNION ALL '
      'SELECT t.id, t.to_account_id, t.date, 0, t.converted '
      'FROM transactions t '
      'WHERE t.deleted = 0 AND t.status = \'done\' AND t.kind = \'move\'';

  /// Every move that counts in an account, in its currency.
  Future<List<AccountMove>> moves() async {
    final rows = await _db
        .customSelect(_movesSql, readsFrom: {_db.transactions, _db.accounts})
        .get();
    return [
      for (final r in rows)
        (
          transaction: r.read<String>('tx'),
          account: r.read<String>('account'),
          at: r.read<DateTime>('date'),
          change: r.read<int>('change'),
          debt: r.read<bool>('debt'),
        ),
    ];
  }

  /// The sum of each account's [moves], and the date of its first one.
  Future<Map<String, ({int change, DateTime first})>> _balanceChanges() async {
    final rows = await _db
        .customSelect(
          'SELECT account, SUM(change) AS change, MIN(date) AS first '
          'FROM ($_movesSql) GROUP BY account',
          readsFrom: {_db.transactions, _db.accounts},
        )
        .get();
    return {
      for (final r in rows)
        r.read<String>('account'): (
          change: r.read<int>('change'),
          first: r.read<DateTime>('first'),
        ),
    };
  }

  static const _allInMain = 'accounts_all_in_main';

  /// Whether Comptes shows every amount in the main currency.
  Future<bool> allInMain() async {
    final row =
        await (_db.select(_db.preferences)
              ..where((p) => p.name.equals(_allInMain) & p.deleted.not()))
            .getSingleOrNull();
    return row?.value == 'true';
  }

  Future<void> setAllInMain(bool on) async {
    final existing = await (_db.select(
      _db.preferences,
    )..where((p) => p.name.equals(_allInMain))).getSingleOrNull();
    final version = await _nextVersion();
    if (existing == null) {
      await _db
          .into(_db.preferences)
          .insert(
            PreferencesCompanion.insert(
              id: const Uuid().v7(),
              version: version,
              deviceId: _db.deviceId,
              name: _allInMain,
              value: '$on',
            ),
          );
    } else {
      await (_db.update(
        _db.preferences,
      )..where((p) => p.id.equals(existing.id))).write(
        PreferencesCompanion(
          value: Value('$on'),
          version: Value(version),
          deviceId: Value(_db.deviceId),
          deleted: const Value(false),
        ),
      );
    }
  }

  Future<String> createType({
    required String name,
    required String icon,
  }) async {
    final id = const Uuid().v7();
    await _db
        .into(_db.accountTypes)
        .insert(
          AccountTypesCompanion.insert(
            id: id,
            version: await _nextVersion(),
            deviceId: _db.deviceId,
            name: _cleanName(name),
            icon: icon,
          ),
        );
    return id;
  }

  /// A type of the user's own, renamed or with another icon.
  Future<void> updateType(
    String id, {
    required String name,
    required String icon,
  }) async {
    await (_db.update(_db.accountTypes)..where((t) => t.id.equals(id))).write(
      AccountTypesCompanion(
        name: Value(_cleanName(name)),
        icon: Value(icon),
        version: Value(await _nextVersion()),
        deviceId: Value(_db.deviceId),
      ),
    );
  }

  /// How many accounts, archived ones included, are of type [id].
  Future<int> typeUse(String id) async {
    final key = AccountType.custom(id).key;
    final rows = await (_db.select(
      _db.accounts,
    )..where((a) => a.deleted.not() & a.type.equals(key))).get();
    return rows.length;
  }

  /// Removes a type of the user's own; never one an account still uses
  /// (PRODUCT: « changez-les d'abord »).
  Future<void> removeType(String id) async {
    if (await typeUse(id) > 0) {
      throw StateError('accounts still use type $id');
    }
    await (_db.update(_db.accountTypes)..where((t) => t.id.equals(id))).write(
      AccountTypesCompanion(
        deleted: const Value(true),
        version: Value(await _nextVersion()),
        deviceId: Value(_db.deviceId),
      ),
    );
  }

  /// The user's own types, in the order they were created.
  Future<List<CustomAccountType>> types() async {
    final rows =
        await (_db.select(_db.accountTypes)
              ..where((t) => t.deleted.not())
              ..orderBy([(t) => OrderingTerm.asc(t.id)]))
            .get();
    return [
      for (final r in rows)
        CustomAccountType(id: r.id, name: r.name, icon: r.icon),
    ];
  }

  Future<void> _write(String id, AccountsCompanion changes) async {
    await (_db.update(_db.accounts)..where((a) => a.id.equals(id))).write(
      changes.copyWith(
        version: Value(await _nextVersion()),
        deviceId: Value(_db.deviceId),
      ),
    );
  }
}
