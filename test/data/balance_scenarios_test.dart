import 'dart:math';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kibuo/data/account_repository.dart';
import 'package:kibuo/data/currency_repository.dart';
import 'package:kibuo/data/database.dart';
import 'package:kibuo/data/transaction_repository.dart';
import 'package:kibuo/domain/money/money.dart';
import 'package:kibuo/ui/transactions/overdraft_check.dart';

/// Balances on sequences drawn at random, but replayable (a fixed seed),
/// as the edge cases list asks (docs/CAS-PARTICULIERS.md). Whatever the
/// moments (around midnight, before an account's start) and the kinds,
/// each balance is its start plus every saved operation, worked out here
/// without the database; and the overdraft check refuses exactly what
/// would end below zero. tool/check.sh runs it in Lubumbashi and New York
/// time.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final now = DateTime(2026, 11, 29, 20);
  final base = DateTime(2026, 11, 26);
  const moments = [(0, 5), (0, 59), (1, 6), (1, 59), (2, 1), (12, 0), (23, 59)];

  for (var seed = 1; seed <= 12; seed++) {
    test('scenario $seed: balances and the floor agree', () async {
      final db = KibuoDatabase(NativeDatabase.memory(), deviceId: 's$seed');
      addTearDown(db.close);
      final rng = Random(seed);
      await CurrencyRepository(db).ensurePrimaryCurrency('US');
      final accounts = AccountRepository(db);
      final ops = TransactionRepository(db);

      // Three accounts, started as the form does: a day's midnight in
      // universal time.
      final ids = <String>[];
      final expected = <String, int>{};
      for (var i = 0; i < 3; i++) {
        final day = base.add(Duration(days: rng.nextInt(3)));
        final opening = rng.nextInt(50000);
        final id = await accounts.create(
          name: 'C$i',
          type: AccountType.cash,
          opening: Money(opening, 'USD'),
          openingDate: DateTime.utc(day.year, day.month, day.day),
        );
        ids.add(id);
        expected[id] = opening;
      }

      for (var k = 0; k < 40; k++) {
        final (h, m) = moments[rng.nextInt(moments.length)];
        final day = base.add(Duration(days: rng.nextInt(5) - 1));
        final at = DateTime(day.year, day.month, day.day, h, m);
        if (at.isAfter(now)) continue;
        final from = ids[rng.nextInt(ids.length)];
        final amount = 100 + rng.nextInt(20000);
        final fees = rng.nextBool() ? 0 : rng.nextInt(300);
        final String id;
        final Map<String, int> effect;
        switch (rng.nextInt(3)) {
          case 0:
            id = await ops.create(
              kind: EntryKind.income,
              accountId: from,
              categoryId: 'default-salary',
              paid: Money(amount, 'USD'),
              fees: fees,
              date: at,
            );
            effect = {from: amount - fees};
          case 1:
            id = await ops.create(
              kind: EntryKind.expense,
              accountId: from,
              categoryId: 'default-taxi',
              paid: Money(amount, 'USD'),
              fees: fees,
              date: at,
            );
            effect = {from: -(amount + fees)};
          default:
            final to = ids[(ids.indexOf(from) + 1 + rng.nextInt(2)) % 3];
            id = await ops.createTransfer(
              fromId: from,
              toId: to,
              sent: Money(amount, 'USD'),
              fees: fees,
              date: at,
            );
            effect = {from: -(amount + fees), to: amount};
        }
        // Some are deleted or set aside: they no longer count.
        switch (rng.nextInt(10)) {
          case 0:
            await ops.delete(id);
          case 1:
            await ops.ignore(id);
          default:
            for (final MapEntry(:key, :value) in effect.entries) {
              expected[key] = expected[key]! + value;
            }
        }
      }

      final infos = await accounts.accounts();
      for (final a in infos) {
        expect(
          a.balance.minor,
          expected[a.id],
          reason: 'seed $seed, ${a.name}',
        );
      }
      // Without overdraft, an outflow passes exactly when it ends at zero
      // or above.
      for (final a in infos) {
        final balance = expected[a.id]!;
        final out = 1 + rng.nextInt(2 * balance.abs() + 1000);
        final refusal = checkOverdraft(
          accounts: infos,
          after: {a.id: -out},
          date: now,
        );
        expect(
          refusal == null,
          balance - out >= 0,
          reason: 'seed $seed, ${a.name}: $balance less $out',
        );
      }
    });
  }
}
