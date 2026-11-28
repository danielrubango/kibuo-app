import 'package:flutter_test/flutter_test.dart';
import 'package:kibuo/domain/accounts/account_use.dart';
import 'package:kibuo/domain/transactions/entry_total.dart';

/// Which account the entry proposes, and in which order the accounts come
/// (PRODUCT, 28 November 2026).
void main() {
  final now = DateTime(2026, 11, 28, 20);
  AccountUse use(String account, int daysAgo, {String? to, EntryKind? kind}) =>
      (
        account: account,
        to: to,
        kind: kind ?? (to == null ? EntryKind.expense : EntryKind.transfer),
        at: now.subtract(Duration(days: daysAgo)),
      );

  test('the most used over 90 days first, else the order of Comptes', () {
    final uses = [
      use('cash', 1),
      use('cash', 2),
      use('cash', 3),
      use('bank', 4),
      // Too long ago to count.
      use('mpesa', 91),
      use('mpesa', 120),
    ];
    expect(orderByUse(['mpesa', 'bank', 'cash', 'savings'], uses, now), [
      'cash',
      'bank',
      'mpesa',
      'savings',
    ]);
  });

  test(
    'a transfer counts for the account it leaves and the one it reaches',
    () {
      final uses = [use('bank', 2, to: 'savings'), use('cash', 3)];
      expect(orderByUse(['cash', 'bank', 'savings'], uses, now), [
        'cash',
        'bank',
        'savings',
      ], reason: 'one use each: the order of Comptes');
      expect(
        orderByUse(['cash', 'bank', 'savings'], [...uses, use('bank', 5)], now),
        ['bank', 'cash', 'savings'],
      );
    },
  );

  test('the account of the last operation of the same kind', () {
    final uses = [
      use('cash', 20),
      use('mpesa', 3),
      use('bank', 1, kind: EntryKind.income),
      // An account no longer offered, and one ahead of now: passed over.
      use('archived', 2),
      use('cash', -1),
    ];
    final accounts = ['cash', 'mpesa', 'bank'];
    expect(lastUsed(EntryKind.expense, accounts, uses, now), 'mpesa');
    expect(lastUsed(EntryKind.income, accounts, uses, now), 'bank');
    expect(lastUsed(EntryKind.transfer, accounts, uses, now), isNull);
  });
}
